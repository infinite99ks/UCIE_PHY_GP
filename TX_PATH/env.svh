class env extends uvm_env;
    `uvm_component_utils(env)

    //add handles for the 3 agents
    ltsm_agent agnt_ltsm;
    link_agent agnt_link;
    rdi_agent  agnt_rdi;

    tb_scoreboard sbd;
    tx_coverage_collector cov;
    error_summary_observer err_obs;

    //Sequencer Pool
    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();

    function void get_sequencers(); 
        sqrs.add("ltsm_sqr", agnt_ltsm.get_sequencer()); 
        sqrs.add( "rdi_sqr", agnt_rdi.get_sequencer()); 
    endfunction 
    
    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        //add the agents to the factory here
        agnt_ltsm =     ltsm_agent::type_id::create("agnt_ltsm", this);
        agnt_rdi  =     rdi_agent::type_id::create("agnt_rdi", this);
        agnt_link =     link_agent::type_id::create("agnt_link", this);
        sbd       =     tb_scoreboard::type_id::create("sbd",  this);
        cov       =     tx_coverage_collector::type_id::create("cov", this);
        err_obs   =     error_summary_observer::type_id::create("err_obs", this);
        agnt_link.is_active = UVM_PASSIVE;
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
        get_sequencers();
        agnt_ltsm.ap.connect(sbd.ltsm_axp);
        agnt_ltsm.ap.connect(cov.imp_ltsm);
        agnt_ltsm.ap.connect(err_obs.analysis_export);

        agnt_rdi.ap.connect (sbd.rdi_axp);
        agnt_rdi.ap.connect(cov.imp_rdi);

        agnt_link.ap.connect(sbd.link_axp);
        agnt_link.ap.connect(cov.imp_tx_link);
        
    endfunction
endclass