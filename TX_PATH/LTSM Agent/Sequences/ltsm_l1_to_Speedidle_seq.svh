class ltsm_l1_to_Speedidle_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_l1_to_Speedidle_seq)

  function new(string name = "ltsm_l1_to_Speedidle_seq");
    super.new(name);
  endfunction


  task body();
    `uvm_info(get_type_name(),"Running l1 & exit to MBTRAIN.SPEEDIDLE", UVM_MEDIUM)

    send_enc(ENC_l1_to_speedidle);
    send_enc(ENC_MBTRAIN_SPEEDIDLE);
  endtask
endclass