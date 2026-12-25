class ltsm_base_sequence extends uvm_sequence #(ltsm_seq_item);
    `uvm_object_utils(ltsm_base_sequence)

    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    int unsigned  num_sweeps=1;
    rand logic apply_reversal = 0;
    rand logic apply_deg = 0;
    //rand degrade_counter = 0;

    constraint reversal_c {
        apply_reversal dist {1:/50 , 0:/50};
    }
    constraint deg_c {
        apply_deg dist {1:/80 , 0:/20};
    }
    function new (string name = "ltsm_base_sequence");
        super.new(name);
    endfunction
    
    static ltsm_map_encodings_e last_map_code = DEGRADE_TO_0_15_LANES;
    ltsm_map_encodings_e ordered_map_code[] = {DEGRADE_TO_0_15_LANES,DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES,
                                                DEGRADE_TO_0_3_LANES,DEGRADE_TO_4_7_LANES,DEGRADE_NOT_POSSIBLE};
    ltsm_encodings_e  tx_point_tests_q[$]={
        ENC_D2C_TX_INIT_HND, 
        ENC_TX_EYE_LFSR_CLEAR,
        ENC_TX_EYE_PAT_GEN ,
        ENC_D2C_TX_RESULT_HND ,
        ENC_D2C_TX_END_INIT_HND  };

    ltsm_encodings_e  rx_point_tests_q[$]={
        ENC_D2C_RX_INIT_HND ,
        ENC_RX_EYE_LFSR_CLEAR,
        ENC_RX_EYE_PAT_GEN ,
        ENC_D2C_RX_RESULT_HND,
        ENC_D2C_RX_SWEEP_RESULT_HND,
        ENC_D2C_RX_END_INIT_HND};
    
    task send_enc(ltsm_encodings_e enc, ltsm_map_encodings_e map_code = last_map_code);
        bit tx_flag = 0;
        
        `uvm_info(get_type_name(),
        $sformatf("Sending encoding: %0s", enc.name()), UVM_HIGH)
        
        while (!tx_flag) begin
            start_item(tr);

            if (!tr.randomize() with {tr.i_tx_encoding   == enc; }) begin
            `uvm_fatal(get_type_name(),
                $sformatf("Randomization failed for encoding %0s", enc.name()))
            end
            tr.i_lane_map_code = map_code ;
            `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
            
            finish_item(tr);
            get_response(rsp);

            if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
                tx_flag = 1'b1;
            end
            last_map_code = map_code;
        end
    endtask

    function void rand_sweeps ();
        num_sweeps = $urandom_range(1,4);
        $sformatf("number of sweeps is %d",num_sweeps);
    endfunction

    function void rand_map_code();
        if (!tr.randomize(i_lane_map_code))
            `uvm_error("RAND", "randomize failed for i_lane_map_code")
        last_map_code = tr.i_lane_map_code;
    endfunction

    function logic do_reversal();
        if (!this.randomize(apply_reversal))
            `uvm_error("RAND", "randomize failed for apply_reversal")
        return this.apply_reversal;
    endfunction

    function logic do_deg();
        if (!this.randomize(apply_deg))
            `uvm_error("RAND", "randomize failed for apply_deg")
        return this.apply_deg;
    endfunction
endclass