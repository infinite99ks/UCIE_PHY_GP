class ltsm_l1_to_trainerror_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_l1_to_trainerror_seq)
function new(string name = "ltsm_l1_to_trainerror_seq");
    super.new(name);
  endfunction

  task body();
    `uvm_info(get_type_name(),"Running L1 & exit to TRAINERROR", UVM_MEDIUM)
    send_enc(ENC_L1);
    send_enc(ENC_TRAINERROR);
    send_enc(ENC_RESET);
  endtask
endclass