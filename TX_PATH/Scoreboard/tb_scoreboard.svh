//----------------------------------------------------------------------
// This scoreboard architecture just connects sub-components. 
// Since the scoreboard only declares analysis_exports and not 
//   analysis_imp ports, no write methods are required, just 
//   connections.
//----------------------------------------------------------------------

class tb_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(tb_scoreboard)

    //3 exports (2 input transactions rdi and ltsm, 1 output transaction link)
    uvm_analysis_export #(ltsm_seq_item) ltsm_axp;
    uvm_analysis_export #(rdi_seq_item)  rdi_axp;
    uvm_analysis_export #(link_seq_item) link_axp;

    sb_predictor                  prd;
    sb_comparator                 cmp;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction 

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ltsm_axp  = new("ltsm_axp", this);
        rdi_axp   = new("rdi_axp", this);
        link_axp  = new("link_axp",this); 

        prd       =  sb_predictor::type_id::create("prd", this);
        cmp       = sb_comparator::type_id::create("cmp", this);
    endfunction

    function void connect_phase( uvm_phase phase ); 
        // Connect predictor respective analysis exports
        ltsm_axp.connect(prd.imp_ltsm); 
        rdi_axp.connect(prd.imp_rdi);
        //connect link to comparator actual fifo
        link_axp.connect(cmp.out_ap); 
        // Connect predictor to comparator predicted fifo
        prd.results_ap.connect(cmp.exp_ap); 

        // Feed live LTSM state/reset to comparator (for ACTIVE gating & reset flush)
        ltsm_axp.connect(cmp.imp_ltsm);
        // Dedicated ACTIVE flit channel (active_flit_pkt), separate from training results_ap
        prd.rdi_results_ap.connect(cmp.rdi_exp_ap);

    endfunction 
endclass