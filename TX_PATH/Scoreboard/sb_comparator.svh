// Declares write_ltsm_cmp() imp suffix for receiving live LTSM state transactions
`uvm_analysis_imp_decl(_ltsm_cmp)

class sb_comparator extends uvm_component; 
    `uvm_component_utils(sb_comparator) 
    
    link_seq_item   exp_tr, out_tr;
    active_flit_pkt exp_pkt; // Current expected ACTIVE flit popped once from rdi_expfifo
    static int VECT_CNT, PASS_CNT, ERROR_CNT;

    uvm_analysis_export   #(link_seq_item) exp_ap;
    uvm_analysis_export   #(link_seq_item) out_ap;
    uvm_tlm_analysis_fifo #(link_seq_item) expfifo;
    uvm_tlm_analysis_fifo #(link_seq_item) outfifo;

    // Dedicated ACTIVE comparison channel (kept separate from training expfifo)
    uvm_analysis_imp_ltsm_cmp #(ltsm_seq_item, sb_comparator) imp_ltsm;    // Receives live LTSM state/reset
    uvm_analysis_export       #(active_flit_pkt)              rdi_exp_ap;  // Connects to prd.rdi_results_ap
    uvm_tlm_analysis_fifo     #(active_flit_pkt)              rdi_expfifo; // Holds 1 expected pkt per ACTIVE flit

    // Live LTSM state tracked by write_ltsm_cmp()
    ltsm_encodings_e     cur_state     = ENC_RESET;             // Current LTSM state (gates ACTIVE mode)
    ltsm_map_encodings_e cur_map       = DEGRADE_TO_0_15_LANES; // Active lane map (used for ACTIVE idle Z check)
    half_rate_enable_e   cur_halfrate  = DIFFERENTAIL_CLOCK;    // Clock mode (removable if handled via sb_calc_exp)

    // ACTIVE flit beat-tracking flags (cleared on reset / flit completion)
    bit in_flit       = 1'b0; // 1 while comparing beats 0..num_bits-1 of an ACTIVE flit
    int bit_idx       = 0;    // Current UI beat index within exp_pkt
    int valid_low_cnt = 0;    // Consecutive low o_valid beats mid-flit (detects early truncation)
    int flit_err_cnt  = 0;    // Bit mismatches within the current flit
    int flit_cnt      = 0;    // Total ACTIVE flits seen

    // ACTIVE live clock tracking state (removable if ACTIVE clock checks move to sb_calc_exp)
    bit         clk_ref_valid = 1'b0;  // 0 until first o_clk_p/n reference sample in current state
    logic       prev_clk_p    = 1'b0;  // Previous cycle o_clk_p (differential toggle check)
    logic [1:0] prev_quad     = 2'b00; // Previous {o_clk_p, o_clk_n} (quadrature phase check)
    
    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        exp_ap  = new("exp_ap", this);
        out_ap  = new("out_ap", this); 
        expfifo = new("expfifo", this);
        outfifo = new("outfifo", this);
        // ACTIVE LTSM listener and expected-flit FIFO
        imp_ltsm    = new("imp_ltsm", this);
        rdi_exp_ap  = new("rdi_exp_ap", this);
        rdi_expfifo = new("rdi_expfifo", this);
    endfunction

    function void connect_phase(uvm_phase phase); 
        super.connect_phase(phase);
        exp_ap.connect(expfifo.analysis_export); 
        out_ap.connect(outfifo.analysis_export); 
        // Route incoming ACTIVE expected packets into rdi_expfifo
        rdi_exp_ap.connect(rdi_expfifo.analysis_export);
    endfunction 

    // Tracks live LTSM state and resets ACTIVE flit/clock state on reset or state entry
    function void write_ltsm_cmp(ltsm_seq_item t);
        if (t.reset || t.i_tx_encoding == ENC_RESET) begin
            // Drop stale expected flits and clear beat counters on reset
            rdi_expfifo.flush();
            in_flit       = 1'b0;
            bit_idx       = 0;
            valid_low_cnt = 0;
            clk_ref_valid = 1'b0;
        end
        // Re-lock clock reference phase whenever entering a new LTSM state
        if (cur_state != t.i_tx_encoding)
            clk_ref_valid = 1'b0;

        cur_state    = t.i_tx_encoding;
        cur_map      = t.i_lane_map_code;
        cur_halfrate = t.i_halfrate;
    endfunction

    //------------------------------------------------------------------
    // Main comparison loop (1 iteration = 1 i_clk_l window = 64 i_dclk beats)
    //------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        forever begin
            // Pop expfifo first so write_ltsm_cmp() is guaranteed to have updated
            // cur_state / cur_map / cur_halfrate for this i_clk_l window
            `uvm_info("SB_CMP", "WAITING for expected output", UVM_FULL)
            expfifo.get(exp_tr);
            `uvm_info("SB_CMP", "WAITING for actual output", UVM_FULL)
            outfifo.get(out_tr);

            //skip dummy transactions 
            if (out_tr.is_dummy) continue;

            if (cur_state !== ENC_ACTIVE) begin
                // Non-ACTIVE (training) states: 1-to-1 compare
                if (out_tr.compare(exp_tr)) PASS();
                else                        ERROR();
            end 
            else begin
                // ACTIVE state: unpack the 64 i_dclk beats in out_tr
                for (int cyc = link_seq_item::pNUM_CYCLES-1; cyc >=0; cyc--) begin
                    if (out_tr.i_reset[cyc] === 1'b1 || out_tr.in_active[cyc] !== 1'b1) begin
                        if (out_tr.i_reset[cyc] === 1'b1) rdi_expfifo.flush();
                        in_flit       = 1'b0;
                        bit_idx       = 0;
                        valid_low_cnt = 0;
                        clk_ref_valid = 1'b0;
                        continue;
                    end
                    check_active_beat(
                        out_tr.o_data_out[cyc],
                        out_tr.o_valid[cyc],
                        out_tr.o_clk_p[cyc],
                        out_tr.o_clk_n[cyc],
                        out_tr.o_track[cyc]
                    );
                end
            end
        end
    endtask

    // Extern ACTIVE comparison helpers implemented in sb_cmp_active.svh
    extern function void check_active_beat(
        logic [link_seq_item::pNUM_LANES-1:0] act_data,
        logic                                 act_valid,
        logic                                 act_clk_p,
        logic                                 act_clk_n,
        logic                                 act_track
    );
    extern function void compare_beat(
        logic [link_seq_item::pNUM_LANES-1:0] act_data,
        logic                                 act_valid,
        active_flit_pkt                       pkt,
        int                                   b
    );
    extern function void check_active_idle(logic [link_seq_item::pNUM_LANES-1:0] act_data);
    extern function void check_active_clk(logic act_clk_p, logic act_clk_n, logic act_track);

    //------------------------------------------------------------------
    // Report phase: also catch dropped or incomplete ACTIVE flits
    //------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        if (in_flit) begin
            `uvm_error("SB_ACTIVE_INCOMPLETE",
                $sformatf("End of test mid-flit! Flit #%0d only received %0d/%0d bits.",
                          flit_cnt, bit_idx, exp_pkt.num_bits))
            ERROR_CNT++;
        end
        if (rdi_expfifo.used() != 0) begin
            `uvm_error("SB_ACTIVE_DROPPED",
                $sformatf("End of test with %0d expected ACTIVE flit(s) never transmitted by DUT!",
                          rdi_expfifo.used()))
            ERROR_CNT++;
        end
        if (VECT_CNT && !ERROR_CNT)
        `uvm_info("PASSED",
        $sformatf("\n\n\n*** TEST PASSED - Vectors: %0d Ran / %0d Passed ***\n",
                    VECT_CNT, PASS_CNT), UVM_LOW)
        else
        `uvm_error("FAILED",
        $sformatf("\n\n\n*** TEST FAILED - Vectors: %0d Ran / %0d Passed / %0d Failed ***\n",
                    VECT_CNT, PASS_CNT, ERROR_CNT))
    endfunction 

    function string get_vector_str();
        return($sformatf("\n  EXP: %s\n  ACT: %s",
                    exp_tr.output2string(), out_tr.output2string()));
    endfunction

    function void PASS();
        `uvm_info ("PASS ", $sformatf("[STATE=%s]%s\n",
                    cur_state.name(), get_vector_str()), UVM_HIGH)
        VECT_CNT++;
        PASS_CNT++;
    endfunction

    function void ERROR();
        `uvm_error("ERROR", $sformatf("[MISMATCH: %s] [STATE=%s]%s\n",
                    uvm_default_comparer.miscompares, cur_state.name(), get_vector_str()))
        VECT_CNT++;
        ERROR_CNT++;
    endfunction
endclass 