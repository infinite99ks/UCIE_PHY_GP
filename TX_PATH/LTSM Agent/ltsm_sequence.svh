class ltsm_sequence extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_sequence)

  function new (string name = "ltsm_sequence");
    super.new(name);
  endfunction

  task body;
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    //---------------------------------
    `uvm_info("body", "about to do do_item", UVM_FULL)
    repeat(100) do_item(tr);
  endtask

  task do_item (ltsm_seq_item tr);
    `uvm_info("do_item", "executing", UVM_FULL)
    start_item(tr);
    //randomization of the transaction fields
    finish_item(tr);
  endtask
endclass