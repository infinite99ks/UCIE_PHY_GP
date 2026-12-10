//----------------------------------------------------------------------
// - the predictor only looks at the transaction inputs 
// - the predictor ignores any sampled outputs 
// - the predictor will predict and write the expected output
//----------------------------------------------------------------------
`uvm_analysis_imp_decl(_ltsm_prd)

`uvm_analysis_imp_decl(_rdi_prd)

class sb_predictor extends uvm_component;
    `uvm_component_utils(sb_predictor) 
    
    uvm_analysis_imp_ltsm_prd #(ltsm_seq_item, sb_predictor) imp_ltsm;
    uvm_analysis_imp_rdi_prd #(rdi_seq_item,  sb_predictor) imp_rdi;
    
    //goes to the comparator
    uvm_analysis_port #(link_seq_item) results_ap; 

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction 

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        results_ap = new("results_ap", this);
        imp_ltsm = new("imp_ltsm", this);
        imp_rdi = new("imp_rdi", this);
    endfunction 

    // function void write(trans1 t); 
    //     trans1 exp_tr;
    //     //---------------------------
    //     exp_tr = sb_calc_exp(t); 
    //     results_ap.write(exp_tr); 
    // endfunction 

    function void write_ltsm_prd(ltsm_seq_item t);
        // 1. Update model state (reset, cur_state, cur_map, cur_halfrate)
        // 2. For pattern-gen / training states, generate expected link_seq_item(s)
            exp_link_tr = sb_calc_exp(t);

        //    and push via results_ap.write(exp_tr);

            results_ap.write(exp_link_tr);
    endfunction

    function void write_rdi_prd(rdi_seq_item t);
        // When cur_state == ENC_ACTIVE and t.i_lp_irdy && t.i_lp_valid:
        // serialize/map t.i_lp_data using cur_map & cur_halfrate
        // and push expected link_seq_item(s) via results_ap.write(exp_tr);
    endfunction

    extern function link_seq_item sb_calc_exp(ltsm_seq_item ltsm_tr); 
endclass