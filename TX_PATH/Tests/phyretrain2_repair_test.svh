class phyretrain2_repair_test extends test_base;
    `uvm_component_utils(phyretrain2_repair_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario6_seq;
        phase.raise_objection(this);
        scenario6_seq= vseq_base::type_id::create("scenario6_seq");
        scenario6_seq.set_scenario(SCEN_6);
        repeat(10) scenario6_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass