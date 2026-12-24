class illegal_maps_active_test extends test_base;
    `uvm_component_utils(illegal_maps_active_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq9 vseq;

        phase.raise_objection(this);

        `uvm_info("illegal_maps_active_test", "Starting vseq7", UVM_MEDIUM)
        vseq = vseq9::type_id::create("vseq");
        for(int i=0; i<=10;i++)
            vseq.start(null);

        phase.drop_objection(this);
    endtask
endclass