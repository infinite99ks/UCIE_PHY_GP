// ---------------------------------------------------------------------------
// ltsm_active_seq
// Drives the link into ENC_ACTIVE so RDI flit traffic can begin.
// ---------------------------------------------------------------------------
class ltsm_active_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_active_seq)
function new(string name = "ltsm_active_seq");
    super.new(name);
  endfunction

  task body();
    `uvm_info(get_type_name(),"Running Active sequence", UVM_MEDIUM)
    send_enc(ENC_ACTIVE );
  endtask
endclass