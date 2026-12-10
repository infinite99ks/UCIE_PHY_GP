typedef enum logic [2:0] {
  LINKSPEED_EXIT_LINKINIT   = 3'd0, // No errors / done -> exit to LINKINIT (0x100)
  LINKSPEED_EXIT_REPAIR     = 3'd1, // Errors & repair/degrade available -> exit to MBTRAIN.REPAIR (0x0C0)
  LINKSPEED_EXIT_SPEEDIDLE  = 3'd2, // Errors & no repair/degrade -> speed degrade -> MBTRAIN.SPEEDIDLE (0x0C8)
  LINKSPEED_EXIT_PHYRETRAIN = 3'd3  // Retrain triggered / control reg changed -> PHYRETRAIN (0x0D8)
} linkspeed_exit_e;

class ltsm_mbtrain_linkspeed_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbtrain_linkspeed_seq)

  rand linkspeed_exit_e     exit_sel;
  rand ltsm_map_encodings_e map_code;

  constraint default_linkspeed_c {
    soft exit_sel     == LINKSPEED_EXIT_LINKINIT;
    soft map_code     == DEGRADE_TO_0_15_LANES;
  }

  function new(string name = "ltsm_mbtrain_linkspeed_seq");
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
  
  task do_item();
    ltsm_encodings_e next_enc;
    //Enter MBTRAIN.LINKSPEED (0x0B8)
      send_enc(ENC_MBTRAIN_LINKSPEED);
    // 4K UI LFSR point test 
      send_enc(ENC_TX_EYE_LFSR_CLEAR);
      send_enc(ENC_TX_EYE_PAT_GEN);

    //Resolve next state 
    case (exit_sel)
      LINKSPEED_EXIT_REPAIR:     next_enc = ENC_MBTRAIN_REPAIR;
      LINKSPEED_EXIT_SPEEDIDLE:  next_enc = ENC_MBTRAIN_SPEEDIDLE;
      LINKSPEED_EXIT_PHYRETRAIN: next_enc = ENC_PHYRETRAIN;
      default:                   next_enc = ENC_LINKINIT;
    endcase

    send_enc(next_enc);  
  endtask

  task body();
    //ltsm_encodings_e next_enc;

    `uvm_info(get_type_name(),
      $sformatf("Starting MBTRAIN.LINKSPEED: exit_sel=%0s map_code=%0s", exit_sel.name(), map_code.name()), UVM_MEDIUM)

    do_item();
  endtask
endclass