// ---------------------------------------------------------------------------
// ltsm_l1_seq
// Drives low-power L1 entry and wakeup handshake:
// ENC_L1 -> ENC_L1_STATE -> ENC_EXIT_HS_HND (followed by MBTRAIN.SPEEDIDLE).
// ---------------------------------------------------------------------------
class ltsm_l1_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_l1_seq)
function new(string name = "ltsm_l1_seq");
    super.new(name);
  endfunction

  task body();
    `uvm_info(get_type_name(),"Running L1", UVM_MEDIUM)
    send_enc(ENC_L1);
    send_enc(ENC_L1_STATE);
    send_enc(ENC_EXIT_HS_HND);
  endtask
endclass