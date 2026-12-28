class all_scen_test extends test_base;
    `uvm_component_utils(all_scen_test)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction
    diff_scenarios scen[] ='{SCEN_1,SCEN_2,SCEN_3,SCEN_4,SCEN_5,SCEN_6,SCEN_7};

    task run_phase(uvm_phase phase);
        vseq_base vseq;
        vseq1 special_active_seq;
        phase.raise_objection(this);
        vseq= vseq_base::type_id::create("vseq");
        special_active_seq = vseq1::type_id::create("special_active_seq");
        foreach (scen[i]) begin
            vseq.set_scenario(scen[i]);
            repeat (5)vseq.start(null);
        end   
        special_active_seq.start(null); 
        phase.drop_objection(this);
    endtask
endclass