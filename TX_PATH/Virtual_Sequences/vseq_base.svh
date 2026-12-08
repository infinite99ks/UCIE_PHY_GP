class vseq_base extends uvm_sequence #(uvm_sequence_item);
    `uvm_object_utils(vseq_base)

    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;

    uvm_sequencer_base rdi_sqr;
    uvm_sequencer_base ltsm_sqr;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();

    function new(string name = "vseq_base");
        super.new(name);
    endfunction

    function void set_sqr_handles();
        rdi_sqr  = sqrs.get("rdi_sqr");
        ltsm_sqr = sqrs.get("ltsm_sqr");
    endfunction
endclass
