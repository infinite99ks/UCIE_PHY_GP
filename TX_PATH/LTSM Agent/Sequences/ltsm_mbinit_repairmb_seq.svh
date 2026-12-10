//--------------- MBINIT.REPAIR ----------------
class ltsm_mbinit_repairmb_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbinit_repairmb_seq)
   
   rand ltsm_map_encodings_e map_code; // what if i need to create different sequences for different map codes? I can create a sequence for each map code and then call them from the test.

  function new (string name = "ltsm_sequence");
    super.new(name);
  endfunction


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