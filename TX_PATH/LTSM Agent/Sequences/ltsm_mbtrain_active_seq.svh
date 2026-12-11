class ltsm_mbtrain_active_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_active_seq)
  rand ltsm_map_encodings_e map_code;
  function new(string name = "ltsm_mbtrain_active_seq");
    super.new(name);
  endfunction
  task body();
    `uvm_info(get_type_name(),"Running Active sequence", UVM_MEDIUM)
    send_enc(ENC_ACTIVE);
  endtask
endclass