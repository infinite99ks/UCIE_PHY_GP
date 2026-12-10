class ltsm_trainerror_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_trainerror_seq)
  
  function new(string name = "ltsm_trainerror_seq");
    super.new(name);
  endfunction


  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running TRAINERROR: map_code=%0s ",map_code.name()), UVM_MEDIUM)
    send_enc(ENC_TRAINERROR);
    //to RESET (0x000)
    send_enc(ENC_RESET);
  endtask
endclass