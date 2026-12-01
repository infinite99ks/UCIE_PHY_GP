class env extends uvm_env;
    `uvm_component_utils(env)

    //add handles for the 3 agents
    ltsm_agent agnt_ltsm;
    
    tb_scoreboard sbd;
    // Functional coverage on the dut-output agent
    tb_cover      cov;

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        //add the agents to the factory here
        agnt_ltsm =     tb_agent::type_id::create("agnt", this);
        sbd       =     tb_scoreboard::type_id::create("sbd",  this);
        cov       =     tb_cover::type_id::create("cov",  this);
        // agnt_mon.is_active = UVM_PASSIVE;
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agnt_ltsm.ap.connect(sbd.axp);
        agnt_ltsm.ap.connect(cov.analysis_export);
    endfunction
endclass