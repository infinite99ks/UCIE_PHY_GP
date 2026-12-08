//----------------------------------------------------------------------
// This File: rdi_sequence.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class rdi_sequence extends uvm_sequence #(rdi_seq_item);
  `uvm_object_utils(rdi_sequence)

  function new (string name = "rdi_sequence");
    super.new(name);
  endfunction

  task body;
    rdi_seq_item tr = rdi_seq_item::type_id::create("tr");
    //---------------------------------
    `uvm_info("body", "about to do do_item", UVM_FULL)
    repeat(100) do_item(tr);
  endtask

  task do_item (rdi_seq_item tr);
    `uvm_info("do_item", "executing", UVM_FULL)
    start_item(tr);
    //if (!(tr.randomize() with {tr.rst_n=='1;}))
    if (!(tr.randomize()))
        `uvm_fatal("rdi_S", "rdi_sequence randomization failed")
    `uvm_info("do_item", tr.input2string(), UVM_FULL)
    finish_item(tr);
  endtask
endclass
