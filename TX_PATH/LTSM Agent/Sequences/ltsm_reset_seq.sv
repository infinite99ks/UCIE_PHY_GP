class ltsm_reset_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_reset_seq)

  function new (string name = "ltsm_reset_seq");
    super.new(name);
  endfunction

  task body;
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    //---------------------------------
    `uvm_info("body", "about to do do_item",UVM_MEDIUM)
    //repeat(100)
    do_item(tr);
  endtask

  task do_item (ltsm_seq_item tr);
    `uvm_info("do_item", "executing",UVM_MEDIUM)
    start_item(tr);
    if (!(tr.randomize() with {tr.i_tx_encoding == ENC_RESET; tr.reset == 1'b1;}))
        `uvm_fatal("ltsm_reset_seq", "ltsm_reset_seq randomization failed")
    `uvm_info("do_item", tr.input2string(),UVM_MEDIUM)
    finish_item(tr);
  endtask
endclass