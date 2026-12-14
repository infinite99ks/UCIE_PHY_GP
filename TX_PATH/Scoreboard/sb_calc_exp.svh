function link_seq_item sb_predictor::sb_calc_exp(ltsm_seq_item ltsm_tr); 
    link_seq_item expected = link_seq_item::type_id::create("expected");

    static logic [link_seq_item::pNUM_LANES-1:0] o_data_out;
	static logic                      o_clk_p;
	static logic                      o_clk_n;
	static logic                      o_track;
	static logic                      o_valid;
	static logic 					  o_tx_done;
    //1) fetch current encoding
    ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
    ltsm_map_encodings_e map_code = ltsm_tr.i_lane_map_code;
    //---------------------------
    `uvm_info("CALC #1", ltsm_tr.convert2string(), UVM_FULL)

    //2) if new state enc -> reset pattern counter
    //if(ltsm_tr.do_deep_compare(prev_tr))
    if(prev_state_enc != current_enc) begin
        pattern_counter = 0;
        iterations_counter = 0;

        if(current_enc == ENC_RESET) begin
            reversal_applied = 1'b0;
            degrade_applied = 1'b0;
        end
            
        if(current_enc == ENC_MBINIT_REVERSAL_APPLY) reversal_applied = 1'b1;
        if(current_enc == ENC_MBINIT_REPAIRMB_APPLY_DEGRADE) degrade_applied = 1'b1;
    end
    

    //3) Update Parent State
    if(is_parent_state(current_enc)) parent_state_enc = current_enc;

    // Default free-running alternating clock (overridden by calc_impedance / calc_pattern when needed)
    o_clk_p = clk_toggle;
    o_clk_n = ~clk_toggle;
    clk_toggle = ~clk_toggle;
    if (current_enc == ENC_RESET) begin
        clk_toggle = 1'b0;
    end
    
    //4) Calc Impedance Values
    calc_impedance(expected);
    //Calc pattern
    calc_pattern(ltsm_tr, expected);
    //reverse lanes if reversal was applied
    if(reversal_applied) begin
        apply_reversal(expected);
    end
    //degrade lanes if was degraded
    if(degrade_applied) begin
            apply_degrade(map_code, expected);
    end
    //Calc Proper Tx_done

    prev_state_enc = current_enc;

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
        expected.o_clk_n = 'b1;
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
                expected.o_clk_n    = 'b1;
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
        // ENC_MBINIT_REPAIRCLK_PAT_GEN ,
        // ENC_MBINIT_REPAIRVAL_PAT_GEN ,   
        // ENC_MBINIT_REVERSAL_PER_LANE ,
        // ENC_MBINIT_REVERSAL_APPLY,// ENC_MBINIT_REPAIRMB_APPLY_DEGRADE ,// ENC_MBTRAIN_REPAIR_APPLY_DEGRADE ,
        // ENC_TX_EYE_LFSR_CLEAR        ,
        // ENC_TX_EYE_PAT_GEN           ,
        // ENC_RX_EYE_LFSR_CLEAR        ,
        // ENC_RX_EYE_PAT_GEN: 
        default: return 1'b0;
    endcase
endfunction


function void sb_predictor::calc_pattern(ltsm_seq_item ltsm_tr, link_seq_item expected);
    
    ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
    
    // For pattern regs i write it mirrored 
    // because i will send bits from right(LSB) to left (MSB) 

    //=======================================
    // REPAIR_CLK PATTERN 
    // TX-PATH 04
    //=======================================
    if( current_enc == ENC_MBINIT_REPAIRCLK_PAT_GEN) begin
        logic [23:0] pattern = { { 8{1'b0} }, { 8{2'b01} } };
        //128 iterations of repairclk_pat_gen
        expected.o_clk_p = pattern[pattern_counter];
        expected.o_clk_n = ~pattern[pattern_counter];
        expected.o_track = pattern[pattern_counter];
        
        pattern_counter += 1;
        if(pattern_counter == 24) begin 
            iterations_counter += 1; 
            pattern_counter = 0;
        end
        if(iterations_counter == 128) begin
            expected.o_tx_done = 'b1;

            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=======================================
    // VALID PATTERN 1111_0000 with forwarded clock
    // TX-Path 07
    //=======================================
    else if((current_enc == ENC_MBINIT_REPAIRVAL_PAT_GEN) ||
            (parent_state_enc == ENC_MBTRAIN_VALVREF && current_enc == ENC_RX_EYE_PAT_GEN) ) begin
        logic [7:0] pattern = 8'h0F;
        //128 iterations of valid pattern  1111_0000
        expected.o_valid = pattern[pattern_counter];
        //forwarded clock
        expected.o_clk_p = o_clk_p;
        expected.o_clk_n = o_clk_n;

        pattern_counter += 1;
        if(pattern_counter == 8) begin 
            iterations_counter += 1; 
            pattern_counter = 0;
        end

        if(iterations_counter == 128) begin
            expected.o_tx_done = 'b1;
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
        // Valid pattern repeats every 8 bits (twice per 16-bit Lane ID pattern)
        logic [15:0] pattern = 16'h0F0F;
        // Generate the 16 pattern regs
        reg [15:0] lane_pattern [0:15];

        for (int i = 0; i < 16; i++) begin
            lane_pattern[i] = {4'hA, 8'(i), 4'hA};
        end
        // Per Lane ID pattern
        for (int i = 0; i < 16; i++) begin
            expected.o_data_out[i] = lane_pattern[i][pattern_counter];
        end
        // 128 iterations of valid pattern framing 1111_0000_1111_0000
        expected.o_valid = pattern[pattern_counter];
        //forwarded clock
        expected.o_clk_p = o_clk_p;
        expected.o_clk_n = o_clk_n;
        
        // Increment Counters
        pattern_counter += 1;
        if(pattern_counter == 16) begin 
            iterations_counter += 1; 
            pattern_counter = 0;
        end
        if(iterations_counter == 128) begin
            expected.o_tx_done = 'b1;

            iterations_counter = 0;
        end
        else begin 
            expected.o_tx_done = 'b0;
        end 
    end

    //=======================================
    // 
    //=======================================
    else begin
        expected.o_tx_done = 1;
    end
endfunction

function void sb_predictor::apply_reversal(link_seq_item expected);
    logic [link_seq_item::pNUM_LANES-1:0] orig_data = expected.o_data_out;
    for (int i = 0; i < link_seq_item::pNUM_LANES; i++) begin
        expected.o_data_out[i] = orig_data[link_seq_item::pNUM_LANES - 1 - i];
    end
endfunction

// function automatic void apply_reversal(link_seq_item expected);
//     reverse_expected.do_copy(expected);
//     for (int i = 0; i < 16; i++) begin
//         reverse_expected.o_data_out[i] = expected.o_data_out[15-i];

// endfunction

function void sb_predictor::apply_degrade(ltsm_map_encodings_e i_lane_map_code, link_seq_item expected);
    case (i_lane_map_code)
        DEGRADE_TO_0_7_LANES  : expected.o_data_out[15:8] = 'bz;
        DEGRADE_TO_8_15_LANES : expected.o_data_out[7:0] = 'bz;
        DEGRADE_TO_0_3_LANES  : expected.o_data_out[15:4] = 'bz;
        DEGRADE_TO_4_7_LANES  : begin
            expected.o_data_out[3:0] = 'bz;
            expected.o_data_out[15:8] = 'bz;
        end
        DEGRADE_NOT_POSSIBLE: expected.o_data_out = 'bz;
        default               : ;
    endcase

endfunction
