class normal_flow_test extends test_base;
    `uvm_component_utils(normal_flow_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario1_seq;
        phase.raise_objection(this);
        scenario1_seq= vseq_base::type_id::create("scenario1_seq");
        scenario1_seq.set_scenario(SCEN_1);
        repeat(8) scenario1_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass