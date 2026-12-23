`ifndef SB_BASE_VSEQ_SVH
`define SB_BASE_VSEQ_SVH

class sb_base_vseq extends uvm_sequence;
    `uvm_object_utils(sb_base_vseq)
    `uvm_declare_p_sequencer(sb_virtual_sequencer)

    tb_sequencer      ltsm_sqr;
    tx_rx_sequencer    tx_sqr;
    tx_rx_sequencer    rx_sqr;
    phylink_sequencer phylink_sqr;

    function new(string name = "sb_base_vseq");
        super.new(name);
    endfunction

    virtual task body();
        ltsm_sqr    = p_sequencer.ltsm_sqr;
        tx_sqr      = p_sequencer.tx_sqr;
        rx_sqr      = p_sequencer.rx_sqr;
        phylink_sqr = p_sequencer.phylink_sqr;
    endtask

    task send_ltsm(ltsm_seq_item::ltsm_operation_e operation, bit init_start = 1'b0,
                    int unsigned timeout_cycles = 1000,int unsigned wait_cycles = 1,
                    int unsigned reset_cycles   = 3);
        ltsm_seq_item tr;
        tr = ltsm_seq_item::type_id::create("tr");

        start_item(tr, -1, ltsm_sqr);
        tr.operation      = operation;
        tr.init_start     = init_start;
        tr.reset_cycles   = reset_cycles;
        tr.timeout_cycles = timeout_cycles;
        tr.wait_cycles    = wait_cycles;
        finish_item(tr);
    endtask

endclass

`endif
