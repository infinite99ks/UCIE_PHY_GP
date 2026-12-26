class debug_test extends test_base;
    `uvm_component_utils(debug_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ltsm_reset_seq            rst_seq;
        ltsm_dummy_debug_seq dbg_seq; // <-- swap in any sequence to debug

        phase.raise_objection(this);

        // 1) Reset sequence first
        rst_seq = ltsm_reset_seq::type_id::create("rst_seq");
        rst_seq.start(e.agnt_ltsm.get_sequencer());

        // 2) Target sequence to debug
        dbg_seq = ltsm_dummy_debug_seq::type_id::create("dbg_seq");
        dbg_seq.start(e.agnt_ltsm.get_sequencer());

        phase.drop_objection(this);
    endtask
endclass