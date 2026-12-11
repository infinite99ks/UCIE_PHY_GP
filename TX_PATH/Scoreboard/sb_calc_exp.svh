function link_seq_item sb_predictor::sb_calc_exp(ltsm_seq_item ltsm_tr); 
    // declare static state variables that need 
    // to be saved between function calls
    static ltsm_encodings_e prev_state_enc;
    static ltsm_encodings_e parent_state_enc;
    static ltsm_seq_item prev_tr;

    static bit reversal_applied = 1'b0;

    static int pattern_counter;
    static int iterations_counter;

    static logic [link_seq_item::pNUM_LANES-1:0] o_data_out;
	static logic                      o_clk_p;
	static logic                      o_clk_n;
	static logic                      o_track;
	static logic                      o_valid;
	static logic 					  o_tx_done;
    
    link_seq_item expected = link_seq_item::type_id::create("expected");
    link_seq_item reverse_expected = link_seq_item::type_id::create("reverse_expected");
    //---------------------------
    `uvm_info("CALC #1", ltsm_tr.convert2string(), UVM_FULL)
    //1) fetch current encoding
    ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
    //2) if new state enc -> reset pattern counter
    //if(ltsm_tr.do_deep_compare(prev_tr))
    if(prev_state_enc != current_enc) begin
        pattern_counter = 0;
        iterations_counter = 0;

        if(current_enc == ENC_MBINIT_REVERSAL_APPLY) reversal_applied = 1'b1;
    end
    //3) Update Parent State
    if(is_parent_state(current_enc)) parent_state_enc = current_enc;
    
    //4) Update EYE Pattern flags
    if(parent_state_enc == ENC_MBINIT_REPAIRMB && current_enc == ENC_TX_EYE_PAT_GEN);
    // Calc Impedance Values
    calc_impedance(ltsm_tr, expected);
    //Calc pattern
    calc_pattern(ltsm_tr,expected);
    //reverse lanes if reversal was applied
    if(reversal_applied) begin
        apply_reversal(expected);
    end
    //degrade lanes if was degraded
    //Calc Proper Tx_done
    `uvm_info("CALC #2", expected.convert2string(), UVM_FULL)
    return(expected);
endfunction

//===============================================
// helper function to calculate correct impedance
//===============================================
function automatic void calc_impedance(ltsm_seq_item ltsm_tr, link_seq_item expected);
        ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
        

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
            ENC_LINKINIT, ENC_PHYRETRAIN
            ENC_MBTRAIN_SPEEDIDLE: begin
                expected.o_data_out = 'b0;
                expected.o_clk_p    = 'b0;
                expected.o_clk_n    = 'b1;
                expected.o_track    = 'b0;
                expected.o_valid    = 'b0;
            end

            //TX-Path 03
            ENC_MBINIT_REPAIRCLK,ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
                expected.o_data_out = 'bz;
                expected.o_valid    = 'bz;
                //clk and track lanes should be ready to oscillate
            end

            //TX-Path 04
            ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
                expected.o_data_out = 'bz;
                expected.o_valid    = 'bz;

            end

            //TX-Path 05
            ENC_MBINIT_REPAIRVAL,ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
                expected.o_data_out = 'b0;       
            end

            //TX-Path 09 / 14 / 25
            ENC_MBINIT_REVERSAL,ENC_MBINIT_REVERSAL_APPLY,ENC_MBINIT_REVERSAL_PER_LANE,
            ENC_MBINIT_REPAIRMB,ENC_MBINIT_REPAIRMB_APPLY_DEGRADE
            ENC_MBTRAIN_DATAVREF: begin
                expected.o_track = 'b0;       
            end

            //TX-Path 23
            ENC_MBINIT_REPAIRVAL,ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
                expected.o_data_out = 'b0;
                expected.o_track = 'b0;       
            end

            //TX-Path 30 / 31
            ENC_MBTRAIN_RXCLKCAL,ENC_MBTRAIN_VALTRAINCENTER: begin
                expected.o_data_out = 'b0;
                expected.o_valid    = 'b0;

            end

            //TX-Path 34 / 37
            ENC_MBTRAIN_DTC1,ENC_MBTRAIN_DTC2,ENC_MBTRAIN_DATATRAINVREF
            ENC_MBTRAIN_LINKSPEED: begin
                expected.o_track    = 'b0;
            end
            default: ;
        endcase
endfunction

function automatic bool is_parent_state(ltsm_encodings_e enc);
    
    case (enc)
        ENC_RESET,ENC_SBINIT,ENC_MBINIT_PARAM,ENC_MBINIT_CAL,
        ENC_MBINIT_REPAIRCLK,ENC_MBINIT_REPAIRVAL,ENC_MBINIT_REVERSAL,
        ENC_MBINIT_REPAIRMB,ENC_MBTRAIN_VALVREF,ENC_MBTRAIN_DATAVREF,
        ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL,ENC_MBTRAIN_VALTRAINVREF,
        ENC_MBTRAIN_RXDESKEW,ENC_MBTRAIN_DTC2,ENC_MBTRAIN_LINKSPEED,
        ENC_MBTRAIN_REPAIR,ENC_MBTRAIN_SPEEDIDLE,ENC_MBTRAIN_TXSELFCAL,
        ENC_PHYRETRAIN,ENC_TRAINERROR,ENC_MBTRAIN_VALTRAINCENTER,
        ENC_MBTRAIN_DATATRAINVREF,ENC_LINKINIT,ENC_ACTIVE,ENC_L1: begin
            return true;
        end
        // ENC_MBINIT_REPAIRCLK_PAT_GEN ,
        // ENC_MBINIT_REPAIRVAL_PAT_GEN ,   
        // ENC_MBINIT_REVERSAL_PER_LANE ,
        // ENC_MBINIT_REVERSAL_APPLY,// ENC_MBINIT_REPAIRMB_APPLY_DEGRADE ,// ENC_MBTRAIN_REPAIR_APPLY_DEGRADE ,
        // ENC_TX_EYE_LFSR_CLEAR        ,
        // ENC_TX_EYE_PAT_GEN           ,
        // ENC_RX_EYE_LFSR_CLEAR        ,
        // ENC_RX_EYE_PAT_GEN: 
        default: return false;
    endcase
endfunction

// function automatic void calc_txdone(ltsm_seq_item ltsm_tr, link_seq_item expected);
    
//     ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
// endfunction

function automatic void calc_pattern(ltsm_seq_item ltsm_tr, link_seq_item expected);
    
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
    // VALID PATTERN 1111_0000
    // TX-Path 07
    //=======================================
    else if( current_enc == ENC_MBINIT_REPAIRVAL_PAT_GEN) begin
        logic [7:0] pattern = 8'h0F;
        //128 iterations of valid pattern  1111_0000
        expected.o_valid = pattern[pattern_counter];
        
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
        
    end
endfunction

function automatic void apply_reversal(link_seq_item expected);
    reverse_expected.do_copy(expected);
    for (int i = 0; i < 8; i++) begin
        reverse_expected.o_data_out[i] = expected.o_data_out[15-i];
    end
endfunction

function automatic void apply_degrade(ltsm_map_encodings_e i_lane_map_code ,link_seq_item expected);
    case (i_lane_map_code)
        DEGRADE_NOT_POSSIBLE :
        DEGRADE_TO_0_7_LANES : begin
            
        end
        DEGRADE_TO_8_15_LANES:
        DEGRADE_TO_0_3_LANES :
        DEGRADE_TO_4_7_LANES :
        DEGRADE_TO_0_15_LANES:
        default: 
    endcase
    
    DEGRADE_NOT_POSSIBLE  = 3'b000,
    DEGRADE_TO_0_7_LANES  = 3'b001,
    DEGRADE_TO_8_15_LANES = 3'b010,
    DEGRADE_TO_0_3_LANES  = 3'b100,
    DEGRADE_TO_4_7_LANES  = 3'b101,
    DEGRADE_TO_0_15_LANES = 3'b011
endfunction
