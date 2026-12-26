class linkspeed2Repair_test extends test_base;
    `uvm_component_utils(linkspeed2Repair_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario2_seq;
        phase.raise_objection(this);
        scenario2_seq= vseq_base::type_id::create("scenario2_seq");
        scenario2_seq.set_scenario(SCEN_2);
        repeat(10) scenario2_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass