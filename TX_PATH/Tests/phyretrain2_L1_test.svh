class phyretrain2_L1_test extends test_base;
    `uvm_component_utils(phyretrain2_L1_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario7_seq;
        phase.raise_objection(this);
        scenario7_seq= vseq_base::type_id::create("scenario7_seq");
        scenario7_seq.set_scenario(SCEN_7);
        repeat(10) scenario7_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass