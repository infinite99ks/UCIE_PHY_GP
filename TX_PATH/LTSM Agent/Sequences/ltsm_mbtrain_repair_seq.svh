class ltsm_mbtrain_repair_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_repair_seq)

  function new(string name = "ltsm_mbtrain_repair_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e next_enc;
    `uvm_info(get_type_name(),"Starting MBTRAIN.REPAIR with degradation to 8_15", UVM_MEDIUM)
    send_enc(ENC_MBTRAIN_REPAIR);
    send_enc(ENC_MBTRAIN_REPAIR_APPLY_DEGRADE, DEGRADE_TO_8_15_LANES);
  endtask
endclass
