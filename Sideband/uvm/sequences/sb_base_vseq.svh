`ifndef SB_BASE_VSEQ_SVH
`define SB_BASE_VSEQ_SVH

class sb_base_vseq extends uvm_sequence;
    `uvm_object_utils(sb_base_vseq)
    `uvm_declare_p_sequencer(sb_virtual_sequencer)

    sb_ltsm_sequencer    ltsm_sqr;
    sb_txrx_sequencer    tx_sqr;
    sb_txrx_sequencer    rx_sqr;
    sb_phylink_sequencer phylink_sqr;

    function new(string name = "sb_base_vseq");
        super.new(name);
    endfunction

    virtual task body();
        ltsm_sqr    = p_sequencer.ltsm_sqr;
        tx_sqr      = p_sequencer.tx_sqr;
        rx_sqr      = p_sequencer.rx_sqr;
        phylink_sqr = p_sequencer.phylink_sqr;
    endtask
endclass

`endif
