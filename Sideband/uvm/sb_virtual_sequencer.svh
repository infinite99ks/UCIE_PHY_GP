`ifndef SB_VIRTUAL_SEQUENCER_SVH
`define SB_VIRTUAL_SEQUENCER_SVH

class sb_virtual_sequencer extends uvm_sequencer;
    `uvm_component_utils(sb_virtual_sequencer)

    sb_ltsm_sequencer    ltsm_sqr;
    sb_txrx_sequencer    tx_sqr;
    sb_txrx_sequencer    rx_sqr;
    sb_phylink_sequencer phylink_sqr;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
endclass

`endif
