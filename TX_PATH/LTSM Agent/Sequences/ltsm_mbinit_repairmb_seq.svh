//--------------- MBINIT.REPAIR ----------------
class ltsm_mbinit_repairmb_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbinit_repairmb_seq)
   
   rand ltsm_map_encodings_e map_code; // what if i need to create different sequences for different map codes? I can create a sequence for each map code and then call them from the test.

  function new (string name = "ltsm_sequence");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    bit tx_flag=0;
    `uvm_info(get_type_name(), $sformatf("Running %0s seq", enc.name()), UVM_MEDIUM)
    while (!tx_flag)begin
    start_item(tr);
    if (!(tr.randomize() with {tr.i_tx_encoding   == enc;tr.i_lane_map_code == map_code;})) begin
      `uvm_fatal(get_type_name(), $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_HIGH)
    finish_item(tr);
    get_response(rsp);if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask

  task do_item ();
    `uvm_info("do_item", "executing", UVM_MEDIUM)

    // MBINIT.REPAIR: pre-degrade eye pattern -> apply degrade -> post-degrade eye pattern
    send_enc(ENC_MBINIT_REPAIRMB);
    send_enc(ENC_TX_EYE_LFSR_CLEAR);
    send_enc(ENC_TX_EYE_PAT_GEN);

    //If degrade is not possible, exit to TRAINERROR; otherwise apply degrade & resend eye pattern
    if (map_code == DEGRADE_NOT_POSSIBLE) begin
      send_enc(ENC_TRAINERROR);
    end
    else begin
      send_enc(ENC_MBINIT_REPAIRMB_APPLY_DEGRADE);
      send_enc(ENC_TX_EYE_LFSR_CLEAR);
      send_enc(ENC_TX_EYE_PAT_GEN);
    end
  endtask

  task body();
    `uvm_info(get_type_name(), $sformatf("Running MBINIT.REPAIR with map_code=%0s", map_code.name()), UVM_MEDIUM)
     do_item();
  endtask

endclass