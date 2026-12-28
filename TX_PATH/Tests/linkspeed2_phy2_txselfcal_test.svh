class linkspeed2_phy2_txselfcal_test extends test_base;
    `uvm_component_utils(linkspeed2_phy2_txselfcal_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        vseq_base scenario5_seq;
        phase.raise_objection(this);
        scenario5_seq= vseq_base::type_id::create("scenario5_seq");
        scenario5_seq.set_scenario(SCEN_5);
        repeat(10) scenario5_seq.start(null);
        phase.drop_objection(this);
    endtask
endclass