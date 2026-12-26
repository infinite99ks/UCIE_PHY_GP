class linkspeed2speedidle_test extends test_base;
    `uvm_component_utils(linkspeed2speedidle_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario3_seq;
        phase.raise_objection(this);
        scenario3_seq= vseq_base::type_id::create("scenario3_seq");
        scenario3_seq.set_scenario(SCEN_3);
        repeat(10) scenario3_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass