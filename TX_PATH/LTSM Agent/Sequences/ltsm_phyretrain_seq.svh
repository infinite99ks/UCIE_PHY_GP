// ---------------------------------------------------------------------------
// ltsm_phyretrain_seq
// Drives PHYRETRAIN synchronization and next-state selection handshakes:
// ENC_PHYRETRAIN -> ENC_PHYRETRAIN_RETRAIN_HND -> ENC_PHYRETRAIN_START_REQ_HND.
// ---------------------------------------------------------------------------
class ltsm_phyretrain_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_phyretrain_seq)
  function new(string name = "ltsm_phyretrain_seq");
    super.new(name);
  endfunction
  task body();
    `uvm_info(get_type_name(),"Running PHYRETRAIN",UVM_MEDIUM)
    send_enc(ENC_PHYRETRAIN);
    send_enc( ENC_PHYRETRAIN_RETRAIN_HND);
    send_enc(ENC_PHYRETRAIN_START_REQ_HND);
  endtask
endclass
