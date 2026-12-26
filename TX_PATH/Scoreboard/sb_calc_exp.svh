function link_seq_item sb_predictor::sb_calc_exp(ltsm_seq_item ltsm_tr); 
    link_seq_item expected = link_seq_item::type_id::create("expected");

    static logic [link_seq_item::pNUM_CYCLES-1:0][link_seq_item::pNUM_LANES-1:0] o_data_out;
	static logic [link_seq_item::pNUM_CYCLES-1:0]    o_clk_p;
	static logic [link_seq_item::pNUM_CYCLES-1:0]     o_clk_n;
	static logic [link_seq_item::pNUM_CYCLES-1:0]     o_track;
	static logic [link_seq_item::pNUM_CYCLES-1:0]     o_valid;
	static logic [link_seq_item::pNUM_CYCLES-1:0]	  o_tx_done;
    //1) fetch current encoding
    ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
    ltsm_map_encodings_e map_code = ltsm_tr.i_lane_map_code;
    //---------------------------
    `uvm_info("CALC #1", ltsm_tr.convert2string(), UVM_FULL)

     // 2) Reset counters on reset or state change
    if (ltsm_tr.reset || prev_state_enc != current_enc) begin
        pattern_counter    = 0;
        iterations_counter = 0;
    end

    // 3) Reset persistent DUT state & update parent state
    if (ltsm_tr.reset || current_enc == ENC_RESET) begin
        parent_state_enc = ENC_RESET;
        reversal_applied = 1'b0;
        degrade_applied  = 1'b0;
        latched_map_code = DEGRADE_TO_0_15_LANES;
    end 
    else begin
        // 4) Update Parent State
        if(is_parent_state(current_enc)) parent_state_enc = current_enc;
    end
    
    // 5) Calc Impedance Values
    calc_impedance(expected);

    // 6) Calc pattern
    if (!ltsm_tr.reset)
        calc_pattern(ltsm_tr, expected);
    else
        expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;

    // 7) Reverse lanes if reversal was already applied on a prior cycle
    if(reversal_applied) begin
        apply_reversal(expected);
    end

    // 8) Degrade lanes if degrade was already applied on a prior cycle
    if(degrade_applied) begin
        apply_degrade(latched_map_code, expected);
    end

    // 9) Update registered state at the END (models always_ff @(posedge i_clk_l) at t1)
    if (!ltsm_tr.reset && current_enc != ENC_RESET) begin
        if (current_enc == ENC_MBINIT_REVERSAL_APPLY)
            reversal_applied = 1'b1;

        if ((current_enc == ENC_MBINIT_REPAIRMB_APPLY_DEGRADE ||
             current_enc == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE) &&
            (map_code != DEGRADE_NOT_POSSIBLE)) begin
            degrade_applied  = 1'b1;
            latched_map_code = map_code;
        end
    end

    // 10) Store previous values in static vars
    prev_state_enc = current_enc;
    o_clk_p = expected.o_clk_p;
    o_clk_n = expected.o_clk_n;
    o_data_out = expected.o_data_out;
    o_track = expected.o_track;
    o_tx_done = expected.o_tx_done;
    
    `uvm_info("CALC #2", expected.convert2string(), UVM_FULL)
    return(expected);
endfunction

//===============================================
// helper function to calculate correct impedance
//===============================================
function void sb_predictor::calc_impedance(link_seq_item expected);        
        // when not performing actions relevant to the state
        // This is a common case by the standard for almost all substates
        // any odd cases will trigger the respective case statements
        // and it will override this default values
        
        expected.o_data_out = 'b0; 
        expected.o_clk_p = 'b0;
        expected.o_clk_n = (cur_halfrate == DIFFERENTAIL_CLOCK)?
                        64'hFFFF_FFFF_FFFF_FFFF: 64'h0;
        expected.o_valid = 'b0;
        expected.o_track = 'b0;  

        case (parent_state_enc)
            //TX-Path 01
            ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
            ENC_MBTRAIN_TXSELFCAL, ENC_TRAINERROR, ENC_L1: begin
                expected.o_data_out = 'bz;
                expected.o_clk_p    = 'bz;
                expected.o_clk_n    = 'bz;
                expected.o_track    = 'bz;
                expected.o_valid    = 'bz;
            end
            //TX-Path 02 / 28
            ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_REPAIR, 
            ENC_LINKINIT, ENC_PHYRETRAIN: begin
                expected.o_data_out = 'b0;
                expected.o_clk_p    = 'b0;
                expected.o_clk_n    = (cur_halfrate == DIFFERENTAIL_CLOCK)?
                                        64'hFFFF_FFFF_FFFF_FFFF: 64'h0;
                expected.o_track    = 'b0;
                expected.o_valid    = 'b0;
            end

            //TX-Path 03
            ENC_MBINIT_REPAIRCLK: begin
                expected.o_data_out = 'bz;
                expected.o_valid    = 'bz;
            end

            //TX-Path 06
            ENC_MBINIT_REPAIRVAL: begin
                expected.o_data_out = 'b0; 
                expected.o_valid    = 'bz;   // tri-stated when not sending VALTRAIN     
            end

            //TX-Path 09 / 14 / 25 / 34 / 37
            ENC_MBINIT_REVERSAL,
            ENC_MBINIT_REPAIRMB,
            ENC_MBTRAIN_DATAVREF,
            ENC_MBTRAIN_DTC1,ENC_MBTRAIN_DTC2,ENC_MBTRAIN_DATATRAINVREF,
            ENC_MBTRAIN_RXDESKEW, ENC_MBTRAIN_LINKSPEED: begin
                expected.o_track = 'b0;      
            end

            //TX-Path 23 / 31
            ENC_MBTRAIN_VALVREF,
            ENC_MBTRAIN_VALTRAINCENTER,ENC_MBTRAIN_VALTRAINVREF: begin
                expected.o_data_out = 'b0;
                expected.o_track = 'b0;   
            end

            //TX-Path 30
            ENC_MBTRAIN_RXCLKCAL: begin
                expected.o_data_out = 'b0;
                expected.o_valid    = 'b0;
            end
            default: ;
        endcase
endfunction

function bit sb_predictor::is_parent_state(ltsm_encodings_e enc);
    
    case (enc)
        ENC_RESET,ENC_SBINIT,ENC_MBINIT_PARAM,ENC_MBINIT_CAL,
        ENC_MBINIT_REPAIRCLK,ENC_MBINIT_REPAIRVAL,ENC_MBINIT_REVERSAL,
        ENC_MBINIT_REPAIRMB,ENC_MBTRAIN_VALVREF,ENC_MBTRAIN_DATAVREF,
        ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL,ENC_MBTRAIN_VALTRAINVREF,
        ENC_MBTRAIN_RXDESKEW,ENC_MBTRAIN_DTC2,ENC_MBTRAIN_LINKSPEED,
        ENC_MBTRAIN_REPAIR,ENC_MBTRAIN_SPEEDIDLE,ENC_MBTRAIN_TXSELFCAL,
        ENC_PHYRETRAIN,ENC_TRAINERROR,ENC_MBTRAIN_VALTRAINCENTER,
        ENC_MBTRAIN_DATATRAINVREF,ENC_LINKINIT,ENC_ACTIVE,ENC_L1: begin
            return 1'b1;
        end
        default: return 1'b0;
    endcase
endfunction


function void sb_predictor::calc_pattern(ltsm_seq_item ltsm_tr, link_seq_item expected);
    
    ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
    logic [63:0] fwd_clk_pat_p;
    logic [63:0] fwd_clk_pat_n;
    if(cur_halfrate == DIFFERENTAIL_CLOCK) begin
        fwd_clk_pat_p = {32{2'b10}};
        fwd_clk_pat_n = {32{2'b01}};
    end
    else if(cur_halfrate == QUADRATURE_CLOCK) begin
        fwd_clk_pat_p = {16{4'b1100}};
        fwd_clk_pat_n = {16{4'b0110}};
    end

    //=======================================
    // REPAIR_CLK PATTERN 
    // TX-PATH 04
    //=======================================
    if( current_enc == ENC_MBINIT_REPAIRCLK_PAT_GEN) begin
        
        // Differential clock mode
        if(cur_halfrate == DIFFERENTAIL_CLOCK) begin
            //128 iterations of repairclk_pat_gen
            // the pattern doesnt fit in 64 bits
            // there will be overlapping between successive transactions sampled from monitor
            // the pattern (4 iteraitons) will be divided over 3 successive transactions
            logic [47:0] pattern = {{ 16{2'b10} },{ 8{2'b00} }};
            logic [63:0] item0 = {pattern , {pattern[47:32]}};
            logic [63:0] item1 = {pattern[31:0], pattern[47:16]};
            logic [63:0] item2 = {pattern[15:0], pattern};

            case (pattern_counter % 3)
                0: begin
                    expected.o_clk_p = item0;
                    expected.o_clk_n = ~item0;
                    expected.o_track = item0;
                end
                1: begin
                    expected.o_clk_p = item1;
                    expected.o_clk_n = ~item1;
                    expected.o_track = item1;
                end
                2: begin
                    expected.o_clk_p = item2;
                    expected.o_clk_n = ~item2;
                    expected.o_track = item2;

                    iterations_counter += 4;
                end
                default: ;
            endcase
        end

        // Quad rate mode
        else if(cur_halfrate == QUADRATURE_CLOCK) begin
            //128 iterations of repairclk_pat_gen
            // the pattern doesnt fit in 64 bits
            // there will be overlapping between successive transactions sampled from monitor
            // the pattern (2 iterations) will be divided over 3 successive transactions
            logic [95:0] pattern_q_p = {{ 16{4'b1100} },{ 8{4'b0000} }};
            logic [95:0] pattern_q_n = {1'b0,pattern_q_p[95:1]}; // 90 deg phase diff
            
            logic [63:0] item0_p = {pattern_q_p[95:32]};
            logic [63:0] item1_p = {pattern_q_p[31:0], pattern_q_p[95:64]};
            logic [63:0] item2_p = {pattern_q_p[63:0]};

            logic [63:0] item0_n = {pattern_q_n[95:32]};
            logic [63:0] item1_n = {pattern_q_n[31:0], pattern_q_n[95:64]};
            logic [63:0] item2_n = {pattern_q_n[63:0]};

            case (pattern_counter % 3)
                0: begin
                    expected.o_clk_p = item0_p;
                    expected.o_clk_n = item0_n;
                    expected.o_track = item0_p;
                end
                1: begin
                    expected.o_clk_p = item1_p;
                    expected.o_clk_n = item1_n;
                    expected.o_track = item1_p;
                end
                2: begin
                    expected.o_clk_p = item2_p;
                    expected.o_clk_n = item2_n;
                    expected.o_track = item2_p;

                    iterations_counter += 2;
                end
                default: ;
            endcase
        end

        //common  iteration increment steps for both modes
        pattern_counter +=1;
        if(iterations_counter == 128) begin
            expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;

            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=======================================
    // VALID PATTERN 1111_0000 with forwarded clock
    // TX-Path 07/24/32/33
    //=======================================
    else if((current_enc == ENC_MBINIT_REPAIRVAL_PAT_GEN) ||
            (parent_state_enc == ENC_MBTRAIN_VALVREF && current_enc == ENC_RX_EYE_PAT_GEN) || 
            (parent_state_enc == ENC_MBTRAIN_VALTRAINCENTER && current_enc == ENC_TX_EYE_PAT_GEN)||
            (parent_state_enc == ENC_MBTRAIN_VALTRAINVREF && current_enc == ENC_RX_EYE_PAT_GEN)) begin
        logic [63:0] pattern = {8{ 8'hF0 }};
        //128 iterations of valid pattern  1111_0000
        expected.o_valid = pattern;
        //forwarded clock
        expected.o_clk_p = fwd_clk_pat_p;
        expected.o_clk_n = fwd_clk_pat_n;

        iterations_counter += 8;

        if(iterations_counter == 128) begin
            expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;
            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=======================================
    // PER LANE ID PATTERN WITH VALID FRAMING
    // and forward clock
    // TX-PATH 10 / 12 /15 
    //=======================================
    else if(current_enc == ENC_MBINIT_REVERSAL_PER_LANE ||
            (parent_state_enc == ENC_MBINIT_REPAIRMB && current_enc == ENC_TX_EYE_PAT_GEN) ) begin
        // Valid pattern 
        logic [63:0] pattern = {8{ 8'hF0 }};
        // Generate the 16 pattern regs
        reg [63:0] lane_pattern [0:15];

        for (int i = 0; i < 16; i++) begin
            lane_pattern[i] = {4{4'h5, {<<{8'(i)}}, 4'h5}};
        end
        // Per Lane ID pattern
        for (int i = 0; i < 16; i++) begin
            expected.set_lane_word(i, lane_pattern[i]);
        end
        // 128 iterations of valid pattern framing 1111_0000_1111_0000
        expected.o_valid = pattern;
        //forwarded clock
        expected.o_clk_p = fwd_clk_pat_p;
        expected.o_clk_n = fwd_clk_pat_n;
        
        // Increment Counters
        iterations_counter += 4; 

        if(iterations_counter == 128) begin
            expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;

            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=======================================
    // LFSR based Patterns with valid framing and forward clocks
    // TX-Path 26/27 (MBTRAIN.DATAVREF) RX init
    // Tx-Path 35 (MBTRAIN.DATATRAINCENTER1,2 TX init/ MBTRAIN.DATATRAINVREF RX init)
    // Tx-Path 36/38 (RXDESKEW RX init / LinkSpeed TX init)
    //=======================================
    else if((parent_state_enc == ENC_MBTRAIN_DATAVREF && current_enc == ENC_RX_EYE_PAT_GEN) || 
            (parent_state_enc == ENC_MBTRAIN_DATATRAINVREF && current_enc == ENC_RX_EYE_PAT_GEN)||
            (parent_state_enc == ENC_MBTRAIN_DTC1 && current_enc == ENC_TX_EYE_PAT_GEN)||
            (parent_state_enc == ENC_MBTRAIN_DTC2 && current_enc == ENC_TX_EYE_PAT_GEN)||
            (parent_state_enc == ENC_MBTRAIN_RXDESKEW && current_enc == ENC_RX_EYE_PAT_GEN)||
            (parent_state_enc == ENC_MBTRAIN_LINKSPEED && current_enc == ENC_TX_EYE_PAT_GEN)) begin
        // Valid framing pattern (8 frames of 1111_0000 per 64-UI window)
        logic [63:0] pattern = {8{ 8'hF0 }};

        // Seed is reloaded in write_ltsm_prd() on ENC_TX/RX_EYE_LFSR_CLEAR
        lfsr_pattern_model();

        // Write each lane's 64-bit word (lfsr_pattern[i][0] maps to o_data_out[63][i])
        for (int i = 0; i < 16; i++) begin
            expected.set_lane_word(i, {<<{lfsr_pattern[i]}});
        end
        expected.o_valid = pattern;
        expected.o_clk_p = fwd_clk_pat_p;
        expected.o_clk_n = fwd_clk_pat_n;
        //4K UI of continuous mode LFSR pattern (bit by bit )
        iterations_counter += 64; 

        if(iterations_counter == 4096) begin
            expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;
            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=============================
    //RX CLK CAL free running clock
    //=============================
    else if(current_enc == ENC_RXCLKCAL_CLK_SHIFT_OP  ) begin
        //forwarded clock
        expected.o_clk_p = fwd_clk_pat_p;
        expected.o_clk_n = fwd_clk_pat_n; 
        expected.o_track = fwd_clk_pat_p;
        expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;
    end
    
    else begin
        expected.o_tx_done = 64'hFFFF_FFFF_FFFF_FFFF;
    end

endfunction

function void sb_predictor::apply_reversal(link_seq_item expected);
    logic [link_seq_item::pNUM_CYCLES-1:0][link_seq_item::pNUM_LANES-1:0] orig_data = expected.o_data_out;
    for (int cycle = 0; cycle < link_seq_item::pNUM_CYCLES; cycle++) begin
        for (int lane = 0; lane < link_seq_item::pNUM_LANES; lane++) begin
            expected.o_data_out[cycle][lane] = orig_data[cycle][link_seq_item::pNUM_LANES - 1 - lane];
        end
    end
        
endfunction

function void sb_predictor::apply_degrade(ltsm_map_encodings_e i_lane_map_code, link_seq_item expected);
    for (int cycle = 0; cycle < link_seq_item::pNUM_CYCLES; cycle++) begin
        case (i_lane_map_code)
            DEGRADE_TO_0_7_LANES  : expected.o_data_out[cycle][15:8] = 'bz;
            DEGRADE_TO_8_15_LANES : expected.o_data_out[cycle][7:0] = 'bz;
            DEGRADE_TO_0_3_LANES  : expected.o_data_out[cycle][15:4] = 'bz;
            DEGRADE_TO_4_7_LANES  : begin
                expected.o_data_out[cycle][3:0] = 'bz;
                expected.o_data_out[cycle][15:8] = 'bz;
            end
            default: ;
        endcase
    end
endfunction
