//----------------------------------------------------------------------
// This File: tb_sequencer.sv
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class rdi_sequencer extends uvm_sequencer #(rdi_seq_item);
  `uvm_component_utils(rdi_sequencer)

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass
