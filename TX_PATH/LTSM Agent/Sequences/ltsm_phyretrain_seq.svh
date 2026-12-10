typedef enum logic [2:0] {
  RETRAIN_EXIT_TXSELFCAL = 3'b001,
  RETRAIN_EXIT_SPEEDIDLE = 3'b010,
  RETRAIN_EXIT_REPAIR    = 3'b100
} phyretrain_exit_e;

class ltsm_phyretrain_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_phyretrain_seq)

  rand phyretrain_exit_e    exit_sel;
  rand ltsm_map_encodings_e map_code;

  constraint default_phyretrain_c {
    soft exit_sel == RETRAIN_EXIT_TXSELFCAL;
    soft map_code == DEGRADE_TO_0_15_LANES;
  }

  function new(string name = "ltsm_phyretrain_seq");
    super.new(name);
  endfunction

  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running PHYRETRAIN , exit_sel=%0s", exit_sel.name()), UVM_MEDIUM)

    send_enc(ENC_PHYRETRAIN);

    // Exit to resolved target state 
    case (exit_sel)
      RETRAIN_EXIT_TXSELFCAL: send_enc(ENC_MBTRAIN_TXSELFCAL);
      RETRAIN_EXIT_SPEEDIDLE: send_enc(ENC_MBTRAIN_SPEEDIDLE);
      RETRAIN_EXIT_REPAIR:    send_enc(ENC_MBTRAIN_REPAIR);
      default:                send_enc(ENC_MBTRAIN_TXSELFCAL);
    endcase
  endtask
endclass