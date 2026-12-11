class ltsm_phyretrain_to_speedidle_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_phyretrain_to_speedidle_seq)

  function new(string name = "ltsm_phyretrain_to_speedidle_seq");
    super.new(name);
  endfunction
  task body();
    `uvm_info(get_type_name(),"Running PHYRETRAIN & SPEEDIDLE sequence", UVM_MEDIUM)
    send_enc(ENC_PHYRETRAIN);
    send_enc(ENC_MBTRAIN_SPEEDIDLE);
  endtask
endclass