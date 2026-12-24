class sending_flit_non_active_test extends test_base;
    `uvm_component_utils(sending_flit_non_active_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq8 vseq;

        phase.raise_objection(this);

        `uvm_info("sending_flit_non_active_test", "Starting vseq8", UVM_MEDIUM)
        vseq = vseq8::type_id::create("vseq");
        for(int i=0; i<=10;i++)
            vseq.start(null);

        phase.drop_objection(this);
    endtask
endclass