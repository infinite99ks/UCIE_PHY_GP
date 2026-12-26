// ---------------------------------------------------------------------------
// ltsm_base_sequence
// Base sequence for all LTSM state-flow sequences.
// - Shares persistent lane-map (`last_map_code`) and `train_error` state
//   across consecutive LTSM sub-sequences (cleared by `ltsm_reset_seq`).
// - Provides `send_enc()` (holds each encoding until `o_tx_done == 1`),
//   TX/RX eye point-test sweep helpers, and randomization helpers.
// ---------------------------------------------------------------------------
class ltsm_base_sequence extends uvm_sequence #(ltsm_seq_item);
    `uvm_object_utils(ltsm_base_sequence)

    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    int unsigned  num_sweeps=1;
    rand logic apply_reversal = 0;
    rand logic apply_deg = 0;
    rand half_rate_enable_e halfrate_cfg = DIFFERENTAIL_CLOCK;
    static bit train_error = 1'b0;          // Set by any sub-sequence aborting to TRAINERROR; cleared in ltsm_reset_seq
    //rand degrade_counter = 0;

    constraint reversal_c {
        apply_reversal dist {1:/50 , 0:/50};
    }
    constraint deg_c {
        apply_deg dist {1:/80 , 0:/20};
    }
    constraint halfrate_cfg_c {
        halfrate_cfg dist {
            DIFFERENTAIL_CLOCK :/ 50,
            QUADRATURE_CLOCK   :/ 50
        };
    }
    function new (string name = "ltsm_base_sequence");
        super.new(name);
    endfunction
    
    static ltsm_map_encodings_e last_map_code = DEGRADE_TO_0_15_LANES; // Persists active lane map across LTSM states
    static half_rate_enable_e   cur_halfrate  = DIFFERENTAIL_CLOCK;    // Persists clock mode (HR/QR) across a full scenario
    ltsm_map_encodings_e ordered_map_code[] = {DEGRADE_TO_0_15_LANES,DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES,
                                                DEGRADE_TO_0_3_LANES,DEGRADE_TO_4_7_LANES,DEGRADE_NOT_POSSIBLE};
    // Standard D2C TX eye point-test substate flow
    ltsm_encodings_e  tx_point_tests_q[$]={
        ENC_D2C_TX_INIT_HND, 
        ENC_TX_EYE_LFSR_CLEAR,
        ENC_TX_EYE_PAT_GEN ,
        ENC_D2C_TX_RESULT_HND ,
        ENC_D2C_TX_END_INIT_HND  };

    // Standard D2C RX eye point-test substate flow
    ltsm_encodings_e  rx_point_tests_q[$]={
        ENC_D2C_RX_INIT_HND ,
        ENC_RX_EYE_LFSR_CLEAR,
        ENC_RX_EYE_PAT_GEN ,
        ENC_D2C_RX_RESULT_HND,
        ENC_D2C_RX_SWEEP_RESULT_HND,
        ENC_D2C_RX_END_INIT_HND};
    
    // Drive `enc` repeatedly with `map_code` until DUT asserts o_tx_done == 1
    task send_enc(ltsm_encodings_e enc, ltsm_map_encodings_e map_code = last_map_code);
        bit tx_flag = 0;
        
        `uvm_info(get_type_name(),
        $sformatf("Sending encoding: %0s", enc.name()), UVM_HIGH)
        
        while (!tx_flag) begin
            start_item(tr);

            if (!tr.randomize() with {
                tr.i_tx_encoding   == enc;
                tr.i_lane_map_code == map_code;
                tr.i_halfrate      == cur_halfrate;
            }) begin
            `uvm_fatal(get_type_name(),
                $sformatf("Randomization failed for encoding %0s", enc.name()))
            end

            `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
            
            finish_item(tr);
            get_response(rsp);

            if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
                tx_flag = 1'b1;
            end
            last_map_code = map_code;
        end
    endtask

    // Pick 1..4 point-test sweeps for the next TX/RX eye training state
    function void rand_sweeps ();
        num_sweeps = $urandom_range(1,4);
        // $sformatf("number of sweeps is %d",num_sweeps);
    endfunction

    // Helper task: TX eye point tests for randomized number of sweeps
  task run_tx_point_tests();
    ltsm_encodings_e tx_pt_q[$] = tx_point_tests_q;
    rand_sweeps();
    while (tx_pt_q.size() > 0) begin
      ltsm_encodings_e curr_enc = tx_pt_q.pop_front();
      send_enc(curr_enc);
      if (curr_enc == ENC_D2C_TX_RESULT_HND) begin
        repeat (num_sweeps - 1) begin
          send_enc(ENC_TX_EYE_LFSR_CLEAR);
          send_enc(ENC_TX_EYE_PAT_GEN);
          send_enc(ENC_D2C_TX_RESULT_HND);
        end
      end
    end
  endtask

  // Helper task: RX eye point tests for randomized number of sweeps
  task run_rx_point_tests();
      ltsm_encodings_e rx_pt_q[$] = rx_point_tests_q;
      rand_sweeps();
      while (rx_pt_q.size() > 0) begin
        ltsm_encodings_e curr_enc = rx_pt_q.pop_front();
        send_enc(curr_enc);
        if (curr_enc == ENC_D2C_RX_RESULT_HND) begin
          repeat (num_sweeps - 1) begin
            send_enc(ENC_RX_EYE_LFSR_CLEAR);
            send_enc(ENC_RX_EYE_PAT_GEN);
            send_enc(ENC_D2C_RX_RESULT_HND);
          end
        end
      end
  endtask

    // Pre-set i_tx_encoding in memory so ltsm_seq_item's state-dependent dist constraints match when randomizing i_lane_map_code.
    // Call this BEFORE send_enc(enc) so the DUT latches the new map_code on the APPLY_DEGRADE cycle itself.
    function void rand_map_code(ltsm_encodings_e enc);
        tr.i_tx_encoding = enc;
        if (!tr.randomize(i_lane_map_code))
            `uvm_error("RAND", "randomize failed for i_lane_map_code")
        last_map_code = tr.i_lane_map_code;
    endfunction

    // Randomize clock mode (50% differential / 50% quadrature) once per RESET/scenario
    function void rand_halfrate();
        if (!this.randomize(halfrate_cfg))
            `uvm_error("RAND", "randomize failed for halfrate_cfg")
        cur_halfrate = this.halfrate_cfg;
    endfunction

    // Randomly decide whether to apply lane reversal during MBINIT.REVERSAL (50/50)
    function logic do_reversal();
        if (!this.randomize(apply_reversal))
            `uvm_error("RAND", "randomize failed for apply_reversal")
        return this.apply_reversal;
    endfunction

    // Randomly decide whether to apply lane degradation during MBINIT.REPAIRMB (80/20)
    function logic do_deg();
        if (!this.randomize(apply_deg))
            `uvm_error("RAND", "randomize failed for apply_deg")
        return this.apply_deg;
    endfunction
endclass