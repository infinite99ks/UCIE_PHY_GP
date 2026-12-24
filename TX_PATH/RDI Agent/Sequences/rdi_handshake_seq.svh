//----------------------------------------------------------------------
// This File: rdi_sequence.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class rdi_handshake_seq extends rdi_base_seq;

  `uvm_object_utils(rdi_handshake_seq)

  rand int unsigned num_cycles;

  constraint cycles{
    soft num_cycles inside{[50:200]};
  }

  function new (string name = "rdi_handshake_seq");
    super.new(name);
  endfunction

  task body;
    `uvm_info("body", "about to do do_item", UVM_FULL)
    repeat(num_cycles) begin
      if (!tr.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")
      drive_cycle();
    end  
    send_idle(10);
  endtask

endclass
