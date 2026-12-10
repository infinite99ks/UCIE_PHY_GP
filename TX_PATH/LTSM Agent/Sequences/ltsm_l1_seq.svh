class ltsm_l1_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_l1_seq)

  rand bit exit_to_speedidle;

  constraint default_l1_c {
    soft exit_to_speedidle == 1'b1;
  }

  function new(string name = "ltsm_l1_seq");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    bit tx_flag=0;
    `uvm_info(get_type_name(),
      $sformatf("Sending encoding: %0s", enc.name()), UVM_HIGH)
    while (!tx_flag)begin
    start_item(tr);
    if (!tr.randomize() with {
      tr.i_tx_encoding   == enc;
    }) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
    finish_item(tr);
    get_response(rsp);
    if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask

  task body();
    `uvm_info(get_type_name(),$sformatf("Running L1:  exit_to_speedidle=%0b", exit_to_speedidle), UVM_MEDIUM)

    send_enc(ENC_L1);
    if (exit_to_speedidle) begin
      send_enc(ENC_MBTRAIN_SPEEDIDLE);
    end
  endtask
endclass