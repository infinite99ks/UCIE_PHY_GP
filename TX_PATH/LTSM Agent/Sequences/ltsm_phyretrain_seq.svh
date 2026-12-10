typedef enum logic [2:0] {
  RETRAIN_EXIT_TXSELFCAL = 3'b001,
  RETRAIN_EXIT_SPEEDIDLE = 3'b010,
  RETRAIN_EXIT_REPAIR    = 3'b100
} phyretrain_exit_e;

class ltsm_phyretrain_seq extends uvm_sequence #(ltsm_seq_item);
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

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    bit tx_flag=0;
    while (!tx_flag)begin
    start_item(tr);
    if (!(tr.randomize() with {
      tr.i_tx_encoding   == enc;
      tr.i_lane_map_code == map_code;
    })) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_HIGH)
    finish_item(tr);
    get_response(rsp);if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask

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