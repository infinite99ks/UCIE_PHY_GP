`ifndef SB_VIRTUAL_SEQUENCER_SVH
`define SB_VIRTUAL_SEQUENCER_SVH

class sb_virtual_sequencer extends uvm_sequencer;
    `uvm_component_utils(sb_virtual_sequencer)

    tb_sequencer      ltsm_sqr;
    tx_rx_sequencer   tx_sqr;
    tx_rx_sequencer   rx_sqr;
    phylink_sequencer phylink_sqr;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
endclass

`endif
