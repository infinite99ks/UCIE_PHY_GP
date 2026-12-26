// ---------------------------------------------------------------------------
// ltsm_trainerror_seq
// Drives the TRAINERROR abort path: ENC_TRAINERROR -> ENC_TRAINERROR_WAIT.
// Started by vseq_base whenever any LTSM sub-sequence sets `train_error = 1`.
// ---------------------------------------------------------------------------
class ltsm_trainerror_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_trainerror_seq)
  
  function new(string name = "ltsm_trainerror_seq");
    super.new(name);
  endfunction


  task body();
    `uvm_info(get_type_name(),"Running TRAINERROR", UVM_MEDIUM)
    send_enc(ENC_TRAINERROR);
    send_enc(ENC_TRAINERROR_WAIT);
  endtask
endclass