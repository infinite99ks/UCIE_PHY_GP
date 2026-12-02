class ltsm_l1_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_l1_seq)

  rand ltsm_map_encodings_e map_code;
  rand bit                  exit_to_speedidle;

  constraint default_l1_c {
    soft map_code          == DEGRADE_TO_0_15_LANES;
    soft exit_to_speedidle == 1'b1;
  }

  function new(string name = "ltsm_l1_seq");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");

    `uvm_info(get_type_name(),
      $sformatf("Sending encoding: %0s", enc.name()), UVM_HIGH)
    start_item(tr);
    if (!tr.randomize() with {
      tr.reset           == 1'b0;
      tr.i_tx_encoding   == enc;
      tr.i_lane_map_code == map_code;
      tr.i_halfrate      == hr_sel;
    }) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
    finish_item(tr);
  endtask

  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running L1: map_code=%0s exit_to_speedidle=%0b",map_code.name(), exit_to_speedidle), UVM_MEDIUM)

    send_enc(ENC_L1);
    if (exit_to_speedidle) begin
      send_enc(ENC_MBTRAIN_SPEEDIDLE);
    end
  endtask
endclass