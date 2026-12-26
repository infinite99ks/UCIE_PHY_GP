// ---------------------------------------------------------------------------
// ltsm_reset_seq
// Drives ENC_RESET with reset asserted until o_tx_done == 1, and resets shared
// LTSM state (`last_map_code` -> full x16, `train_error` -> 0) for a new run.
// ---------------------------------------------------------------------------
class ltsm_reset_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_reset_seq)

  function new (string name = "ltsm_reset_seq");
    super.new(name);
  endfunction

  task body;
  
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    bit tx_flag=0;
    // Reset shared LTSM state and pick a clock mode (HR or QR) for the upcoming scenario
    last_map_code = DEGRADE_TO_0_15_LANES;
    train_error   = 1'b0;
    rand_halfrate();
    `uvm_info(get_type_name(),
              $sformatf("Starting RESET state (clock mode: %0s)", cur_halfrate.name()),
              UVM_MEDIUM)
    while (!tx_flag)begin
    do_item(tr);
    get_response(rsp);
    if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end

    `uvm_info(get_type_name(),
              $sformatf("RESET complete: o_tx_done=%0b", rsp.o_tx_done),
              UVM_MEDIUM)
  endtask

  task do_item (ltsm_seq_item tr);
    `uvm_info(get_type_name(), "executing ltsm_reset_seq ",UVM_MEDIUM)
    start_item(tr);
    if (!(tr.randomize() with {
        tr.i_tx_encoding   == ENC_RESET;
        tr.reset           == 1'b1;
        tr.i_lane_map_code == last_map_code;
        tr.i_halfrate      == cur_halfrate;
    }))
        `uvm_fatal(get_type_name(), "ltsm_reset_seq randomization failed")
    `uvm_info(get_type_name(), tr.input2string(),UVM_MEDIUM)
    finish_item(tr);
  endtask
endclass