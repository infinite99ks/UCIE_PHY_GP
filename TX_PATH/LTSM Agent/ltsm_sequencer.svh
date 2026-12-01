class ltsm_sequencer extends uvm_sequencer #(ltsm_seq_item);
  `uvm_component_utils(ltsm_sequencer)

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass