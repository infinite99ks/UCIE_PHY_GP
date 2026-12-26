class linkspeed2_phy2_speedidle_test extends test_base;
    `uvm_component_utils(linkspeed2_phy2_speedidle_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario4_seq;
        phase.raise_objection(this);
        scenario4_seq= vseq_base::type_id::create("scenario4_seq");
        scenario4_seq.set_scenario(SCEN_4);
        repeat(10) scenario4_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass