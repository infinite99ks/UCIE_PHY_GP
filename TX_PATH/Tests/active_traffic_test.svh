class active_traffic_test extends test_base;
    `uvm_component_utils(active_traffic_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        // vseq7 vseq;

        // phase.raise_objection(this);

        // `uvm_info("active_traffic_test", "Starting vseq7", UVM_MEDIUM)
        // vseq = vseq7::type_id::create("vseq");
        // for(int i=0; i<10;i++)
        //     vseq.start(null);

        // phase.drop_objection(this);
    endtask
endclass