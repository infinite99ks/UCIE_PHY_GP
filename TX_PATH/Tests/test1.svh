class test1 extends test_base;
    `uvm_component_utils(test1)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // task run_phase(uvm_phase phase);
    //     vseq1 vseq;

    //     phase.raise_objection(this);

    //     `uvm_info("test1", "Starting vseq1", UVM_MEDIUM)
    //     vseq = vseq1::type_id::create("vseq");
    //     vseq.start(null);

    //     phase.drop_objection(this);
    // endtask
endclass