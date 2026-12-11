class ltsm_mbtrain_linkspeed_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_linkspeed_seq)
 function new(string name = "ltsm_mbtrain_linkspeed_seq");
    super.new(name);
  endfunction

  task body();
  
    `uvm_info(get_type_name(),"Starting MBTRAIN.LINKSPEED", UVM_MEDIUM)

    send_enc(ENC_MBTRAIN_LINKSPEED);
    send_enc(ENC_TX_EYE_LFSR_CLEAR);
    send_enc(ENC_TX_EYE_PAT_GEN);
  endtask
endclass
