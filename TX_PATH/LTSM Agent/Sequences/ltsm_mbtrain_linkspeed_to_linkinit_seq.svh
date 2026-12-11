class ltsm_mbtrain_linkspeed_to_linkinit_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_linkspeed_to_linkinit_seq)
  function new(string name = "ltsm_mbtrain_linkspeed_to_linkinit_seq");
    super.new(name);
  endfunction
  task body();
      `uvm_info(get_type_name(), "Running MBTRAIN.LINKSPEED sequence & MBTRAIN.LINKINIT sequence ", UVM_MEDIUM)
      send_enc(ENC_MBTRAIN_LINKSPEED);
      send_enc(ENC_TX_EYE_LFSR_CLEAR);
      send_enc(ENC_TX_EYE_PAT_GEN);
      send_enc( ENC_LINKINIT);
  endtask
endclass