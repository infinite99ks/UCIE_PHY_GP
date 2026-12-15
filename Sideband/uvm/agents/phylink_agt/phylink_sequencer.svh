class phylink_sequencer extends uvm_sequencer #(phylink_seq_item);
  `uvm_component_utils(phylink_sequencer)

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass
