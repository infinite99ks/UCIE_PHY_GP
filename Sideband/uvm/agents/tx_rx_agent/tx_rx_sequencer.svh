class tx_rx_sequencer extends uvm_sequencer #(tx_rx_item);
  `uvm_component_utils(tx_rx_sequencer)

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass
