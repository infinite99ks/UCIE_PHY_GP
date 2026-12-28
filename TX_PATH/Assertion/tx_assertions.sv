`include "uvm_macros.svh"

module tx_assertions #(
    parameter int pNUM_LANES = 16
) (
    input logic                  i_clk_l,
    input logic                  i_dclk,
    input logic                  i_reset,
    input logic [8:0]            i_tx_encoding,
    input logic                  i_halfrate,
    input  logic [2:0]           i_lane_map_code,
    input logic                  o_clk_p,
    input logic                  o_clk_n,
    input logic                  o_track,
    input logic                  o_tx_done,
    input logic                  o_valid,
    input logic [pNUM_LANES-1:0]   o_data_out,   
    // Internal tx_path signal (accessible via bind!)
    input logic [pNUM_LANES-1:0] enable_lfsr
);

    import uvm_pkg::*;
    import ltsm_shared_pkg::*;

    //--------------
    // helper flags
    //--------------

    ltsm_encodings_e parent_main_state;
    ltsm_encodings_e parent_main_state_q;
    ltsm_encodings_e prev_main_state;
    ltsm_encodings_e tx_enc;
    ltsm_map_encodings_e map_code;
    
    assign tx_enc = ltsm_encodings_e'(i_tx_encoding);
    assign parent_main_state = (i_tx_encoding[8:7] == 2'b11) ? 
            parent_main_state_q : ltsm_encodings_e'({i_tx_encoding[8:3], 3'b000});
    
    always_ff @(posedge i_dclk or posedge i_reset) begin
        if (i_reset) begin
            parent_main_state_q <= ENC_RESET;
            prev_main_state     <= ENC_RESET;
        end
        else if ((i_tx_encoding[8:7] != 2'b11) && (i_tx_encoding[2:0] == 3'b000) && (tx_enc != parent_main_state_q)) begin
            parent_main_state_q <= tx_enc;
            prev_main_state     <= parent_main_state_q;
        end
    end

    always_ff @(posedge i_clk_l or posedge i_reset) begin
        if (i_reset)begin
            map_code <= DEGRADE_TO_0_15_LANES; // default full x16
        end
        else begin
            //track applied lane_map_code on degrade apply substates
            if (((tx_enc == ENC_MBINIT_REPAIRMB_APPLY_DEGRADE) || (tx_enc == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE)) &&
                (i_lane_map_code == 3'b001 || i_lane_map_code == 3'b010 || i_lane_map_code == 3'b011 || i_lane_map_code == 3'b100 || i_lane_map_code == 3'b101))
                map_code <= ltsm_map_encodings_e'(i_lane_map_code);
        end
    end

    function automatic bit data_held_low_for_map(
    ltsm_map_encodings_e   map,
    logic [pNUM_LANES-1:0] data
);
    case (map)
        DEGRADE_TO_0_15_LANES: return (data === 16'h0000);
        DEGRADE_TO_0_7_LANES : return (data[7:0]  === 8'h00) && (data[15:8] === 8'bz);
        DEGRADE_TO_8_15_LANES: return (data[15:8] === 8'h00) && (data[7:0]  === 8'bz);
        DEGRADE_TO_0_3_LANES : return (data[3:0]  === 4'h0)  && (data[15:4] === 12'bz);
        DEGRADE_TO_4_7_LANES : return (data[7:4]  === 4'h0)  && (data[15:8] === 8'bz) && (data[3:0] === 4'bz);
        default              : return 1'b1;
    endcase
    endfunction


    //////////////////////////////////////////////////////////
    // STATE FLAGS
    //////////////////////////////////////////////////////////
    wire in_repairclk    = (tx_enc == ENC_MBINIT_REPAIRCLK_PAT_GEN);
    wire in_repairval    = (tx_enc == ENC_MBINIT_REPAIRVAL_PAT_GEN);
    wire in_reversal_pat = (tx_enc == ENC_MBINIT_REVERSAL_PER_LANE);
    wire in_eye_pat      = (tx_enc == ENC_TX_EYE_PAT_GEN) ||
                            (tx_enc == ENC_RX_EYE_PAT_GEN);

    wire in_active       = (tx_enc == ENC_ACTIVE);
    wire in_per_lane_pat = (in_reversal_pat || (parent_main_state == ENC_MBINIT_REPAIRMB && in_eye_pat));
    
    wire in_valid_pat    = (in_repairval || (parent_main_state == ENC_MBTRAIN_VALVREF && tx_enc == ENC_RX_EYE_PAT_GEN) || 
                            (parent_main_state == ENC_MBTRAIN_VALTRAINCENTER && tx_enc == ENC_TX_EYE_PAT_GEN)||
                            (parent_main_state == ENC_MBTRAIN_VALTRAINVREF && tx_enc == ENC_RX_EYE_PAT_GEN));
    
    wire in_lfsr_pat     = (parent_main_state == ENC_MBTRAIN_DATAVREF && tx_enc == ENC_RX_EYE_PAT_GEN) || 
                            (parent_main_state == ENC_MBTRAIN_DATATRAINVREF && tx_enc == ENC_RX_EYE_PAT_GEN)||
                            (parent_main_state == ENC_MBTRAIN_DTC1 && tx_enc == ENC_TX_EYE_PAT_GEN)||
                            (parent_main_state == ENC_MBTRAIN_DTC2 && tx_enc == ENC_TX_EYE_PAT_GEN)||
                            (parent_main_state == ENC_MBTRAIN_RXDESKEW && tx_enc == ENC_RX_EYE_PAT_GEN)||
                            (parent_main_state == ENC_MBTRAIN_LINKSPEED && tx_enc == ENC_TX_EYE_PAT_GEN);
    
    wire in_fwd_clk_cont = in_repairval || in_reversal_pat || in_eye_pat || in_active;
    wire in_any_clk_pat  = in_repairclk || in_fwd_clk_cont;

    wire in_all_tristate  = (tx_enc == ENC_RESET || tx_enc == ENC_SBINIT || tx_enc == ENC_MBINIT_PARAM || tx_enc == ENC_MBINIT_CAL || 
                            tx_enc == ENC_MBTRAIN_TXSELFCAL || tx_enc == ENC_TRAINERROR || tx_enc == ENC_L1);

    wire in_all_held_low = (tx_enc == ENC_MBTRAIN_SPEEDIDLE || tx_enc == ENC_SPEEDIDLE_END_HND|| tx_enc == ENC_MBTRAIN_REPAIR || 
                            tx_enc == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE || tx_enc == ENC_REPAIR_END_HND || 
                            tx_enc == ENC_LINKINIT || tx_enc == ENC_LINKINIT_LP_WAKE_REQ_HND || tx_enc == ENC_LINKINIT_STATE_REQ_HND);
    wire in_phyretrain     = (tx_enc == ENC_PHYRETRAIN || tx_enc == ENC_PHYRETRAIN_RETRAIN_HND || tx_enc== ENC_PHYRETRAIN_START_REQ_HND);
    wire in_mbtrain_data_parent =   (parent_main_state == ENC_MBTRAIN_DATAVREF) || (parent_main_state == ENC_MBTRAIN_DTC1)          ||
                                    (parent_main_state == ENC_MBTRAIN_DTC2) || (parent_main_state == ENC_MBTRAIN_DATATRAINVREF) ||
                                    (parent_main_state == ENC_MBTRAIN_RXDESKEW) || (parent_main_state == ENC_MBTRAIN_LINKSPEED);
    //////////////////////////////////////////////////////////////////
    //---------------------
    // helper sequences 
    //---------------------
    // each period of clkp or clkn is 2 periods of clkd (2 ticks)
    // 16 alternating + 8low cycles sequence 
    sequence s_clk_repair_hr;
        ((o_clk_p === 1'b1 ##1 o_clk_p === 1'b0) [*16]) ##1 (o_clk_p === 1'b0)[*16];
    endsequence

    // Quarter-rate (quadrature): each clock period is 4 i_dclk ticks (1,1,0,0)
    // 16 toggling periods (64 ticks) + 8 low periods (32 ticks) = 96 i_dclk ticks
    sequence s_clk_repair_qr;
        (((o_clk_p === 1'b1)[*2] ##1 (o_clk_p === 1'b0)[*2]) [*16]) ##1 (o_clk_p === 1'b0)[*32];
    endsequence

    sequence s_valid_hr;
        (o_valid === 1'b1 ) [*4] ##1 (o_valid === 1'b0) [*4]; 
    endsequence

    //====================================
    // 0) General shared assertions amongst clock generation states
    //====================================
    // 1) clk_n complement check (half-rate) & 90-degree phase lag check (quarter-rate)
    property p_clk_repair_clkn_hr;
        @(posedge i_dclk) disable iff (i_reset)
        (in_any_clk_pat && i_halfrate) |-> (o_clk_n === ~o_clk_p);
    endproperty

    property p_clk_repair_clkn_qr;
        @(posedge i_dclk) disable iff (i_reset || !in_any_clk_pat)
        (in_any_clk_pat && !i_halfrate) |=> (o_clk_n === $past(o_clk_p));
    endproperty

    // 2) track mirror clk_p check
    property p_clk_repair_track;
        @(posedge i_dclk) disable iff (i_reset)
        (in_repairclk) |-> (o_clk_p === o_track);
    endproperty

    // 3) running clock startup check (HR & QR)
    property p_clk_p_startup;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_any_clk_pat) && i_halfrate) |-> (o_clk_p !== 1'b1)[*1:8] ##1 (o_clk_p === 1'b1);
    endproperty

    property p_clk_p_startup_qr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_any_clk_pat) && !i_halfrate) |-> (o_clk_p !== 1'b1)[*1:12] ##1 (o_clk_p === 1'b1)[*2];
    endproperty

    // 4) Continuous forwarded clock toggling (all non-REPAIRCLK clock states)
    property p_fwd_clk_hr;
        @(posedge i_dclk) disable iff (i_reset || !in_fwd_clk_cont)
        (in_fwd_clk_cont && i_halfrate && (o_clk_p === 1'b1)) // entry check
        |=> (o_clk_p === 1'b0) ##1 (o_clk_p === 1'b1);  // toggling check
    endproperty

    property p_fwd_clk_qr;
        @(posedge i_dclk) disable iff (i_reset || !in_fwd_clk_cont)
        (in_fwd_clk_cont && !i_halfrate && $rose(o_clk_p)) // entry check on rising edge
        |-> (o_clk_p === 1'b1)[*2] ##1 (o_clk_p === 1'b0)[*2] ##1 (o_clk_p === 1'b1); // 1,1,0,0,1
    endproperty
    //====================================
    // 1) clock repair pattern (MBINIT.REPAIRCLK)
    //====================================

    // 1) startup delay latency check (HR & QR)
    property p_clk_repair_startup_hr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && i_halfrate) |-> (!o_tx_done ) ##0 (o_clk_p !== 1'b1) [*1:8] ##1 (o_clk_p === 1'b1);
    endproperty

    property p_clk_repair_startup_qr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && !i_halfrate) |-> (!o_tx_done) ##0 (o_clk_p !== 1'b1)[*1:12] ##1 (o_clk_p === 1'b1)[*2];
    endproperty

    //2) single iteration check
    // first wait for the condition where the o clk pattern goes from being low to starting oscillating
    // on next cycle oclk should be high and halfrate == 1 and tx done == 0 and repairclk gen active
    // only when the antecedant sequence is active it will check for pattern
    property p_clk_repair_pat_hr;
        @(posedge i_dclk) disable iff(i_reset || !in_repairclk)
        (o_clk_p === 1'b0)[*2] 
        ##1 ((o_clk_p === 1'b1) && in_repairclk && i_halfrate && !o_tx_done)
        |-> s_clk_repair_hr;
    endproperty

    // Quarter-rate single iteration check (3+ low cycles guarantees start of 96-UI iteration, not mid-burst 2-cycle low)
    property p_clk_repair_pat_qr;
        @(posedge i_dclk) disable iff (i_reset || !in_repairclk)
        (o_clk_p === 1'b0)[*3]
        ##1 ((o_clk_p === 1'b1) && in_repairclk && !i_halfrate && !o_tx_done)
        |-> s_clk_repair_qr;
    endproperty
    
    //3) 128 iteration repeat check (HR & QR)
    property p_clk_repair_128_itr_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairclk) && i_halfrate) 
        |-> (o_clk_p !== 1'b1)[*1:8] 
        ##1 s_clk_repair_hr[*128];
    endproperty

    property p_clk_repair_128_itr_qr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && !i_halfrate)
        |-> (o_clk_p !== 1'b1)[*1:12]
        ##1 s_clk_repair_qr[*128];
    endproperty
    
    // 4) tx done rise check (HR & QR)
    property p_clk_repair_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairclk) && i_halfrate) // entry trigger
            |->(!o_tx_done && (o_clk_p !== 1'b1))[*1:8] // absorb internal delay cycles
            ##1 (o_clk_p === 1'b1 && !o_tx_done) // anchor to get first pattern bit 
            ##1 (!o_tx_done) [*((126 * 48) - 1)] // 128 iterations
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    property p_clk_repair_tx_done_qr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && !i_halfrate) // entry trigger
            |-> (!o_tx_done && (o_clk_p !== 1'b1))[*1:12] // absorb internal delay cycles
            ##1 (o_clk_p === 1'b1 && !o_tx_done) // anchor to get first pattern bit
            ##1 (!o_tx_done)[*((127 * 96) - 1)] // 128 iterations (12288 UI) minus 1 iteration (96 UI) lookahead
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    //====================================
    // 2) valid pattern (MBINIT.REPAIRVAL)
    //====================================
    
    //1) startup latency check
    property p_val_repair_startup;
        @(posedge i_dclk) disable iff(i_reset)
        $rose(in_valid_pat) |-> (!o_tx_done) 
        ##0 (o_valid !== 1'b1)[*1:8] 
        ##1 (o_valid === 1'b1)[*4];
    endproperty

    //2) single iteration check
    property p_val_repair_1_itr;
        @(posedge i_dclk) disable iff(i_reset || !in_valid_pat)
        ((o_valid === 1'b0)
        ##1 (o_valid === 1'b1 && in_valid_pat && !o_tx_done)) 
        |-> s_valid_hr;
    endproperty

    //3) 128 iteration check
    property p_val_repair_128_itr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_valid_pat)) 
        |-> (o_valid !== 1'b1)[*1:8] 
        ##1 s_valid_hr[*128];
    endproperty

    // 4) tx done check
    property p_val_repair_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_valid_pat)) // entry trigger
            |->(!o_tx_done && (o_valid !== 1'b1))[*1:8] // absorb internal delay cycles
            ##1 (o_valid === 1'b1 && !o_tx_done) // anchor to start counting from first bit
            ##1 (!o_tx_done) [*(128 * 8) -1 -88 ] // 128 iterations (-1 to compensate the anchor cycle)
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    //====================================
    // 3) Per lane ID pattern 
    //====================================
    
    //1) startup latency check
    property p_laneid_startup;
        @(posedge i_dclk) disable iff(i_reset)
        $rose(in_per_lane_pat) |-> (!o_tx_done) 
        ##0 (o_valid !== 1'b1)[*1:70] // delay of 1 logical clock (fifo write delay) + cdc sync delay
        ##1 (o_valid === 1'b1)[*4];
    endproperty

    //2) valid framing check
    property p_laneid_val_framing;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_per_lane_pat)) 
        |-> (o_valid !== 1'b1)[*1:70] 
        ##1 s_valid_hr[*(128*2)];
    endproperty

    // 3) tx done check
    property p_laneid_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_per_lane_pat)) // entry trigger
            |->(!o_tx_done && (o_valid !== 1'b1))[*1:70] // absorb internal delay cycles
            ##1 (o_valid === 1'b1 && !o_tx_done) // anchor to start counting from first bit
            ##1 (!o_tx_done) [*((127 * 16) - 1 - 64)] // 128 iterations - 1 logical cycle + 1 iteration margin for the cdc delays and combinational tx_done
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    // 4) Unscrambled check (LFSR must remain bypassed)
    property p_laneid_lfsr_bypass;
        @(posedge i_clk_l) disable iff (i_reset)
        in_per_lane_pat |-> (enable_lfsr == '0);
    endproperty
    //====================================
    // 4) LFSR pattern 
    //====================================
    
    //1) startup latency check
    property p_lfsr_startup;
        @(posedge i_dclk) disable iff(i_reset)
        $rose(in_lfsr_pat) |-> (!o_tx_done) 
        ##0 (o_valid !== 1'b1)[*1:70] // delay of 1 logical clock (fifo write delay) + cdc sync delay
        ##1 (o_valid === 1'b1)[*4];
    endproperty

    //2) valid framing check
    property p_lfsr_val_framing;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_lfsr_pat)) 
        |-> (o_valid !== 1'b1)[*1:70] 
        ##1 s_valid_hr[*(4096 / 8)]; //512 valid frams
    endproperty

    // 3) tx done check
    property p_lfsr_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_lfsr_pat)) // entry trigger
            |->(!o_tx_done && (o_valid !== 1'b1))[*1:70] // absorb internal delay cycles
            ##1 (o_valid === 1'b1 && !o_tx_done) // anchor to start counting from first bit
            ##1 (!o_tx_done) [*(4096) - 1 -64] // 4096 UI (-1 to compensate the anchor cycle) (-8 to comensate fifo cdc sync)
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    // 4) Unscrambled check (LFSR must remain bypassed)
    property p_lfsr_pat_enable;
        @(posedge i_clk_l) disable iff (i_reset)
        in_lfsr_pat |-> (enable_lfsr == '1);
    endproperty

    /////////////////////////////
    // TX DONE CHECKS BASED ON LOGICAL CLOCK 
    // 1a) REPAIRCLK Half-Rate ( [(128 * 48) / 64] - 1 ) = 95 logical cycles
    property p_clk_repair_tx_done_hr_lclk;
        @(posedge i_clk_l) disable iff (i_reset)
        ($rose(in_repairclk) && i_halfrate) |-> (!o_tx_done)[*95] ##1 $rose(o_tx_done);
    endproperty

    // 1b) REPAIRCLK Quarter-Rate ( [(128 * 96) / 64] - 1 ) = 191 logical cycles
    property p_clk_repair_tx_done_qr_lclk;
        @(posedge i_clk_l) disable iff (i_reset)
        ($rose(in_repairclk) && !i_halfrate) |-> (!o_tx_done)[*191] ##1 $rose(o_tx_done);
    endproperty

    // 2) REPAIRVAL / VAL eye ( [(128 * 8) / 64] - 1 ) = 15 logical cycles
    property p_val_repair_tx_done_hr_lclk;
        @(posedge i_clk_l) disable iff (i_reset)
        $rose(in_valid_pat) |-> (!o_tx_done)[*15] ##1 $rose(o_tx_done);
    endproperty

    // Why use |=> ? 
    // because per lane and lfsr use the deserlializer fifo making their
    // patterns wait for the next logical clock to start
    // unlike in valid patterns they started combinationally 
    // 3) Per-Lane ID ( [(128 * 16) / 64] - 1 ) = 31 logical cycles
    property p_laneid_tx_done_hr_lclk;
        @(posedge i_clk_l) disable iff (i_reset)
        $rose(in_per_lane_pat) |=> (!o_tx_done)[*31] ##1 $rose(o_tx_done);
    endproperty

    // 4) LFSR eye (spec 4096 UI -> 64 i_clk_l; note RTL currently has 31 -> 32)
    property p_lfsr_tx_done_hr_lclk;
        @(posedge i_clk_l) disable iff (i_reset)
        $rose(in_lfsr_pat) |=> (!o_tx_done)[*63] ##1 $rose(o_tx_done);
    endproperty

    /////////////////////////////
    // EXACT-N ITERATION CHECKS (fails if an (N+1)th iteration/frame starts)
    // Uses !== 1'b1 on the trailing cycle so both held-low (0) and tri-state (Z) exits pass,
    // while any extra active pulse (1'b1) fails immediately.
    /////////////////////////////
    property p_clk_repair_exact_128_hr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && i_halfrate)
        |-> (o_clk_p !== 1'b1)[*1:8]
        ##1 s_clk_repair_hr[*128]
        ##1 (o_clk_p !== 1'b1);
    endproperty

    property p_clk_repair_exact_128_qr;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_repairclk) && !i_halfrate)
        |-> (o_clk_p !== 1'b1)[*1:12]
        ##1 s_clk_repair_qr[*128]
        ##1 (o_clk_p !== 1'b1);
    endproperty

    property p_val_repair_exact_128;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_valid_pat))
        |-> (o_valid !== 1'b1)[*1:8]
        ##1 s_valid_hr[*128]
        ##1 (o_valid !== 1'b1);
    endproperty

    property p_laneid_exact_256_frames;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_per_lane_pat))
        |-> (o_valid !== 1'b1)[*1:70]
        ##1 s_valid_hr[*(128*2)]
        ##1 (o_valid !== 1'b1);
    endproperty

    property p_lfsr_exact_512_frames;
        @(posedge i_dclk) disable iff (i_reset)
        ($rose(in_lfsr_pat))
        |-> (o_valid !== 1'b1)[*1:70]
        ##1 s_valid_hr[*(4096 / 8)]
        ##1 (o_valid !== 1'b1);
    endproperty
    //----------------------------------------------------------------------------------------//
    // output lanes assertions //
    property p_lanes_all_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_all_tristate && i_halfrate) |-> (o_clk_p === 1'bz) && (o_track === 1'bz) && (o_valid === 1'bz) && (o_data_out === {pNUM_LANES{1'bz}});
    endproperty
    // 2 cycles (2-FF synchronizer) + 0–1 cycle (half-rate latch) or 0–2 cycles (quarter-rate latch) [8 (or 4 tight) margin]
    property p_lanes_all_held_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_all_held_low && i_halfrate) [*8]|-> (o_clk_p === 1'b0) && (o_track === 1'b0) && (o_valid === 1'b0) && data_held_low_for_map(map_code,o_data_out);
    endproperty

    property p_repairclk_data_val_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_repairclk && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRCLK)) |-> (o_valid === 1'bz) && (o_data_out === {pNUM_LANES{1'bz}});
    endproperty

    // no data_out is transmitted in repairval state so the fifo is already empty
    property p_repairval_idle_lanes;
        @(posedge i_dclk) disable iff (i_reset)
        (in_repairval && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRVAL))|-> data_held_low_for_map(map_code,o_data_out);
    endproperty

    // 2 cycles (2-FF synchronizer) + 0–1 cycle (half-rate latch) or 0–2 cycles (quarter-rate latch) [8 (or 4 tight) margin]
    //Clock Transmitters are held differential low (for differential clocking) or simultaneous low (for Quadrature clocking)
    //When not transmitting the VALTRAIN pattern, the transmitters for TVLD_L is disabled (tri-stated)
    property p_repairval_no_action_enc;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_repairval && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRVAL))|-> (o_track === 1'bz)[*1:8]##1 (o_clk_p === 1'b0);
    endproperty

    property p_reversal_track_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_reversal_pat && i_halfrate && parent_main_state == ENC_MBINIT_REVERSAL )[*8]|-> (o_track === 1'b0) ;
    endproperty

    property p_reversal_no_action_ctrl_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_reversal_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REVERSAL))[*8]
            |-> (o_clk_p === 1'b0) && (o_track === 1'b0) && (o_valid === 1'b0);
    endproperty
    // even though the new encoding has already been sent, the FIFO + serializer still have that last 64-bit word in flight for up to 70 i_dclk cycles (3 FIFO CDC + 2 serializer load + 64 bits + 1 return to ST_IDLE)
    property p_reversal_no_action_data_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_reversal_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REVERSAL))[*70]|-> (o_data_out === {pNUM_LANES{1'b0}});
    endproperty
                                                  
    //degraded lane MBINIT.REPAIRMB Per-Lane ID
    property p_repairmb_0_7_degrade_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state ==  ENC_MBINIT_REPAIRMB)&&(map_code == DEGRADE_TO_0_7_LANES))|->  (o_data_out[15:8] === 8'bzzzz_zzzz) ;
                                                                                                                                    
    endproperty
    property p_repairmb_8_15_degrade_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRMB) && (map_code == DEGRADE_TO_8_15_LANES))|-> (o_data_out[7:0] === 8'bzzzz_zzzz) ;
    endproperty
    property p_repairmb_0_3_degrade_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state  == ENC_MBINIT_REPAIRMB) && (map_code == DEGRADE_TO_0_3_LANES))|-> (o_data_out[15:4] === 12'bzzzz_zzzz_zzzz)  ;
    endproperty
    property p_repairmb_4_7_degrade_tristate;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state ==  ENC_MBINIT_REPAIRMB) && (map_code == DEGRADE_TO_4_7_LANES))|-> ((o_data_out[15:8] === 8'bzzzz_zzzz) && (o_data_out[3:0] === 4'bzzzz));
    endproperty
    property p_repairmb_track_low;
    @(posedge i_dclk) disable iff (i_reset)
    (in_eye_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRMB))[*8]|-> (o_track === 1'b0);
    endproperty

    property p_repairmb_no_action_ctrl_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRMB))[*8] |-> (o_clk_p === 1'b0) && (o_track === 1'b0) && (o_valid === 1'b0);
                                                                                                           
    endproperty
    // even though the new encoding has already been sent, the FIFO + serializer still have that last 64-bit word in flight for up to 70 i_dclk cycles (3 FIFO CDC + 2 serializer load + 64 bits + 1 return to ST_IDLE)
    property p_repairmb_no_action_data_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && (parent_main_state == ENC_MBINIT_REPAIRMB))[*70]|-> data_held_low_for_map(map_code,o_data_out);
                                                                                                
    endproperty
 

    //MBTRAIN.VALVREF Data & Track low
    property p_valvref_data_track_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state == ENC_MBTRAIN_VALVREF))[*8]|->(o_track === 1'b0) && data_held_low_for_map(map_code,o_data_out);
    endproperty

    property p_valvref_no_action_enc;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && (parent_main_state == ENC_MBTRAIN_VALVREF))[*8]|->(o_clk_p===1'b0);
    endproperty

    //MBTRAIN.RXCLKCAL, Data & Valid low
    property p_rxclkcal_data_val_low;
        @(posedge i_dclk) disable iff (i_reset)
        (tx_enc == ENC_RXCLKCAL_CLK_SHIFT_OP && i_halfrate && parent_main_state == ENC_MBTRAIN_RXCLKCAL)[*8]|-> (o_valid === 1'b0)&& data_held_low_for_map(map_code,o_data_out);
    endproperty
    //-------------------------------------
    //MBTRAIN.VALTRAINCENTER, Data & Track low
    property p_valtrain_data_track_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && (parent_main_state == ENC_MBTRAIN_VALTRAINCENTER || parent_main_state == ENC_MBTRAIN_VALTRAINVREF))[*8]|->(o_track === 1'b0)&& data_held_low_for_map(map_code,o_data_out);
    endproperty

    property p_valtrain_no_action_enc;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && (parent_main_state == ENC_MBTRAIN_VALTRAINCENTER || parent_main_state == ENC_MBTRAIN_VALTRAINVREF))[*8]|->(o_clk_p===1'b0);
    endproperty
     
    //MBTRAIN.DATAVREF, DTC1/2, DATATRAINVREF, RXDESKEW, LINKSPEED Track low
    property p_mbtrain_track_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_eye_pat && i_halfrate && in_mbtrain_data_parent)[*8]|->(o_track === 1'b0);
    endproperty
    property p_mbtrain_not_in_eyePat_ctrl_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && in_mbtrain_data_parent)[*8]
            |-> (o_clk_p === 1'b0) && (o_track === 1'b0) && (o_valid === 1'b0);
    endproperty

    property p_mbtrain_not_in_eyePat_data_low;
        @(posedge i_dclk) disable iff (i_reset)
        (!in_eye_pat && i_halfrate && in_mbtrain_data_parent)[*70]
            |-> data_held_low_for_map(map_code,o_data_out);
    endproperty
    //--------------------------------
    //70-cycle margin handles direct ACTIVE -> PHYRETRAIN data complete transmitting before helding low
    property p_phyretrain_from_active_data_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_phyretrain && i_halfrate && (parent_main_state == ENC_PHYRETRAIN) && (prev_main_state == ENC_ACTIVE))[*70] |-> data_held_low_for_map(map_code,o_data_out);
    endproperty
    property p_phyretrain_ctrl_low;
        @(posedge i_dclk) disable iff (i_reset)
        (in_phyretrain && i_halfrate)[*8] |-> (o_clk_p === 1'b0) && (o_track === 1'b0) && (o_valid === 1'b0);
    endproperty
///////////////////////////////////////////////////////////////////////////////////
// COVER AND ASSERT PROPERTIES
/////////////////////////////////////////////////////////////////////////////////

    ////////////////////////
    //0) shared
    ////////////////////////
    covr_shared_clkn_hr : cover  property (p_clk_repair_clkn_hr);
    asrt_shared_clkn_hr : assert property (p_clk_repair_clkn_hr)
        else `uvm_error("SVA_CLK_SHARED", "Half-rate o_clk_n is not the complement of o_clk_p")

    covr_shared_clkn_qr : cover  property (p_clk_repair_clkn_qr);
    asrt_shared_clkn_qr : assert property (p_clk_repair_clkn_qr)
        else `uvm_error("SVA_CLK_SHARED", "Quarter-rate o_clk_n is not 90-degree phase-lagged from o_clk_p")

    covr_shared_track   : cover  property (p_clk_repair_track);
    asrt_shared_track   : assert property (p_clk_repair_track)
        else `uvm_error("SVA_CLK_SHARED", "o_track did not mirror o_clk_p")

    covr_shared_clk_start : cover  property (p_clk_p_startup);
    asrt_shared_clk_start : assert property (p_clk_p_startup)
        else `uvm_error("SVA_CLK_SHARED", "Half-rate o_clk_p failed to start within 8 i_dclk cycles")

    covr_shared_clk_start_qr : cover  property (p_clk_p_startup_qr);
    asrt_shared_clk_start_qr : assert property (p_clk_p_startup_qr)
        else `uvm_error("SVA_CLK_SHARED", "Quarter-rate o_clk_p failed to start within 12 i_dclk cycles")

    covr_shared_fwd_clk_hr : cover  property (p_fwd_clk_hr);
    asrt_shared_fwd_clk_hr : assert property (p_fwd_clk_hr)
        else `uvm_error("SVA_CLK_SHARED", "Continuous half-rate forward clock stopped toggling")

    covr_shared_fwd_clk_qr : cover  property (p_fwd_clk_qr);
    asrt_shared_fwd_clk_qr : assert property (p_fwd_clk_qr)
        else `uvm_error("SVA_CLK_SHARED", "Continuous quarter-rate forward clock failed 1,1,0,0 toggling")
    
    ////////////////////////
    //1) repairclk
    ////////////////////////
    covr_repairclk_startup : cover  property (p_clk_repair_startup_hr);
    asrt_repairclk_startup : assert property (p_clk_repair_startup_hr)
        else `uvm_error("SVA_REPAIRCLK_HR", "REPAIRCLK o_clk_p failed startup delay check")

    covr_repairclk_pat     : cover  property (p_clk_repair_pat_hr);
    asrt_repairclk_pat     : assert property (p_clk_repair_pat_hr)
        else `uvm_error("SVA_REPAIRCLK_HR", "REPAIRCLK o_clk_p failed single 16+8 iteration check")

    covr_repairclk_128_itr : cover  property (p_clk_repair_128_itr_hr);
    asrt_repairclk_128_itr : assert property (p_clk_repair_128_itr_hr)
        else `uvm_error("SVA_REPAIRCLK_HR", "REPAIRCLK o_clk_p failed 128-iteration repetition check")

    covr_repairclk_tx_done : cover  property (p_clk_repair_tx_done_hr);
    asrt_repairclk_tx_done : assert property (p_clk_repair_tx_done_hr)
        else `uvm_error("SVA_REPAIRCLK_HR", "REPAIRCLK failed o_tx_done timing check")

    covr_repairclk_startup_qr : cover  property (p_clk_repair_startup_qr);
    asrt_repairclk_startup_qr : assert property (p_clk_repair_startup_qr)
        else `uvm_error("SVA_REPAIRCLK_QR", "Quarter-rate REPAIRCLK o_clk_p failed startup delay check")

    covr_repairclk_pat_qr     : cover  property (p_clk_repair_pat_qr);
    asrt_repairclk_pat_qr     : assert property (p_clk_repair_pat_qr)
        else `uvm_error("SVA_REPAIRCLK_QR", "Quarter-rate REPAIRCLK o_clk_p failed single 16+8 (96-UI) iteration check")

    covr_repairclk_128_itr_qr : cover  property (p_clk_repair_128_itr_qr);
    asrt_repairclk_128_itr_qr : assert property (p_clk_repair_128_itr_qr)
        else `uvm_error("SVA_REPAIRCLK_QR", "Quarter-rate REPAIRCLK o_clk_p failed 128-iteration repetition check")

    covr_repairclk_tx_done_qr : cover  property (p_clk_repair_tx_done_qr);
    asrt_repairclk_tx_done_qr : assert property (p_clk_repair_tx_done_qr)
        else `uvm_error("SVA_REPAIRCLK_QR", "Quarter-rate REPAIRCLK failed o_tx_done timing check")

    ////////////////////////
    //2) val pattern
    ////////////////////////
    covr_repairval_startup : cover  property (p_val_repair_startup);
    asrt_repairval_startup : assert property (p_val_repair_startup)
        else `uvm_error("SVA_REPAIRVAL", "REPAIRVAL o_valid failed startup delay check")

    covr_repairval_1_itr   : cover  property (p_val_repair_1_itr);
    asrt_repairval_1_itr   : assert property (p_val_repair_1_itr)
        else `uvm_error("SVA_REPAIRVAL", "REPAIRVAL o_valid failed single 1111_0000 iteration check")

    covr_repairval_128_itr : cover  property (p_val_repair_128_itr);
    asrt_repairval_128_itr : assert property (p_val_repair_128_itr)
        else `uvm_error("SVA_REPAIRVAL", "REPAIRVAL o_valid failed 128-iteration repetition check")

    covr_repairval_tx_done : cover  property (p_val_repair_tx_done_hr);
    asrt_repairval_tx_done : assert property (p_val_repair_tx_done_hr)
        else `uvm_error("SVA_REPAIRVAL", "REPAIRVAL failed o_tx_done timing check")
    
    ////////////////////////
    // 3) Per lane id
    ////////////////////////
    covr_laneid_startup     : cover  property (p_laneid_startup);
    asrt_laneid_startup     : assert property (p_laneid_startup)
        else `uvm_error("SVA_LANEID", "Per-Lane ID o_valid failed startup latency check")

    covr_laneid_val_framing : cover  property (p_laneid_val_framing);
    asrt_laneid_val_framing : assert property (p_laneid_val_framing)
        else `uvm_error("SVA_LANEID", "Per-Lane ID failed 256-frame o_valid framing check")

    covr_laneid_tx_done     : cover  property (p_laneid_tx_done_hr);
    asrt_laneid_tx_done     : assert property (p_laneid_tx_done_hr)
        else `uvm_error("SVA_LANEID", "Per-Lane ID failed o_tx_done timing check")

    covr_laneid_lfsr_bypass : cover  property (p_laneid_lfsr_bypass);
    asrt_laneid_lfsr_bypass : assert property (p_laneid_lfsr_bypass)
        else `uvm_error("SVA_LANEID", "Per-Lane ID had LFSR enabled (should be unscrambled)")  

    ////////////////////////
    // 4) LFSR PAT
    ////////////////////////
    covr_lfsr_startup     : cover  property (p_lfsr_startup);
    asrt_lfsr_startup     : assert property (p_lfsr_startup)
        else `uvm_error("SVA_LFSR", "LFSR pattern o_valid failed startup latency check")

    covr_lfsr_val_framing : cover  property (p_lfsr_val_framing);
    asrt_lfsr_val_framing : assert property (p_lfsr_val_framing)
        else `uvm_error("SVA_LFSR", "LFSR pattern failed 512-frame o_valid framing check")

    covr_lfsr_tx_done     : cover  property (p_lfsr_tx_done_hr);
    asrt_lfsr_tx_done     : assert property (p_lfsr_tx_done_hr)
        else `uvm_error("SVA_LFSR", "LFSR pattern failed o_tx_done timing check")

    covr_lfsr_pat_enable  : cover  property (p_lfsr_pat_enable);
    asrt_lfsr_pat_enable  : assert property (p_lfsr_pat_enable)
        else `uvm_error("SVA_LFSR", "LFSR pattern had LFSR disabled (should be scrambled)")
    
    ////////////////////////
    // 5) TX DONE (LOGICAL CLOCK)
    ////////////////////////
    covr_repairclk_tx_done_lclk : cover  property (p_clk_repair_tx_done_hr_lclk);
    asrt_repairclk_tx_done_lclk : assert property (p_clk_repair_tx_done_hr_lclk)
        else `uvm_error("SVA_TX_DONE_LCLK", "REPAIRCLK (HR) failed logical-clock o_tx_done timing check (expected 95 i_clk_l cycles)")

    covr_repairclk_tx_done_qr_lclk : cover  property (p_clk_repair_tx_done_qr_lclk);
    asrt_repairclk_tx_done_qr_lclk : assert property (p_clk_repair_tx_done_qr_lclk)
        else `uvm_error("SVA_TX_DONE_LCLK", "REPAIRCLK (QR) failed logical-clock o_tx_done timing check (expected 191 i_clk_l cycles)")

    covr_repairval_tx_done_lclk : cover  property (p_val_repair_tx_done_hr_lclk);
    asrt_repairval_tx_done_lclk : assert property (p_val_repair_tx_done_hr_lclk)
        else `uvm_error("SVA_TX_DONE_LCLK", "VALID pattern failed logical-clock o_tx_done timing check (expected 15 i_clk_l cycles)")

    covr_laneid_tx_done_lclk    : cover  property (p_laneid_tx_done_hr_lclk);
    asrt_laneid_tx_done_lclk    : assert property (p_laneid_tx_done_hr_lclk)
        else `uvm_error("SVA_TX_DONE_LCLK", "Per-Lane ID failed logical-clock o_tx_done timing check (expected 32 i_clk_l cycles)")

    covr_lfsr_tx_done_lclk      : cover  property (p_lfsr_tx_done_hr_lclk);
    asrt_lfsr_tx_done_lclk      : assert property (p_lfsr_tx_done_hr_lclk)
        else `uvm_error("SVA_TX_DONE_LCLK", "LFSR pattern failed logical-clock o_tx_done timing check (expected 64 i_clk_l cycles)")

    ////////////////////////
    // 6) EXACT-N ITERATION CHECKS
    ////////////////////////
    covr_repairclk_exact_128_hr : cover  property (p_clk_repair_exact_128_hr);
    asrt_repairclk_exact_128_hr : assert property (p_clk_repair_exact_128_hr)
        else `uvm_error("SVA_EXACT_N", "REPAIRCLK (HR) did not stop at exactly 128 iterations")

    covr_repairclk_exact_128_qr : cover  property (p_clk_repair_exact_128_qr);
    asrt_repairclk_exact_128_qr : assert property (p_clk_repair_exact_128_qr)
        else `uvm_error("SVA_EXACT_N", "REPAIRCLK (QR) did not stop at exactly 128 iterations")

    covr_repairval_exact_128    : cover  property (p_val_repair_exact_128);
    asrt_repairval_exact_128    : assert property (p_val_repair_exact_128)
        else `uvm_error("SVA_EXACT_N", "VALID pattern did not stop at exactly 128 iterations")

    covr_laneid_exact_256       : cover  property (p_laneid_exact_256_frames);
    asrt_laneid_exact_256       : assert property (p_laneid_exact_256_frames)
        else `uvm_error("SVA_EXACT_N", "Per-Lane ID did not stop at exactly 256 valid frames (128 iterations)")

    covr_lfsr_exact_512         : cover  property (p_lfsr_exact_512_frames);
    asrt_lfsr_exact_512         : assert property (p_lfsr_exact_512_frames)
        else `uvm_error("SVA_EXACT_N", "LFSR pattern did not stop at exactly 512 valid frames (4096 UI)")
    //--------------------------------------------------------------------------------//

        // All lanes tri-state
    covr_lanes_all_tristate      : cover  property (p_lanes_all_tristate);
    asrt_lanes_all_tristate      : assert property (p_lanes_all_tristate)
        else `uvm_error("SVA_TX_LANES", "Expected all TX lanes tri-stated (Z)")

    // All lanes held low
    covr_lanes_all_held_low      : cover  property (p_lanes_all_held_low);
    asrt_lanes_all_held_low      : assert property (p_lanes_all_held_low)
        else `uvm_error("SVA_TX_LANES", "Expected all active TX lanes held low")

    // MBINIT.REPAIRCLK data & valid tri-state
    covr_repairclk_data_val_z    : cover  property (p_repairclk_data_val_tristate);
    asrt_repairclk_data_val_z    : assert property (p_repairclk_data_val_tristate)
        else `uvm_error("SVA_REPAIRCLK", "o_valid and o_data_out must be tri-stated in REPAIRCLK")

    // MBINIT.REPAIRVAL
    covr_repairval_idle_lanes    : cover  property (p_repairval_idle_lanes);
    asrt_repairval_idle_lanes    : assert property (p_repairval_idle_lanes)
        else `uvm_error("SVA_REPAIRVAL", "o_data_out must be low in REPAIRVAL")

    covr_repairval_no_action     : cover  property (p_repairval_no_action_enc);
    asrt_repairval_no_action     : assert property (p_repairval_no_action_enc)
        else `uvm_error("SVA_REPAIRVAL", "Expected REPAIRVAL no-action lanes tri-stated/low")

    // MBINIT.REVERSAL
    covr_reversal_track_low      : cover  property (p_reversal_track_low);
    asrt_reversal_track_low      : assert property (p_reversal_track_low)
        else `uvm_error("SVA_REVERSAL", "o_track must be low in REVERSAL per-lane pattern")

    covr_reversal_no_act_ctrl    : cover  property (p_reversal_no_action_ctrl_low);
    asrt_reversal_no_act_ctrl    : assert property (p_reversal_no_action_ctrl_low)
        else `uvm_error("SVA_REVERSAL", "o_clk_p, o_track, and o_valid must be low in REVERSAL no-action")

    covr_reversal_no_act_data    : cover  property (p_reversal_no_action_data_low);
    asrt_reversal_no_act_data    : assert property (p_reversal_no_action_data_low)
        else `uvm_error("SVA_REVERSAL", "o_data_out must be low in REVERSAL no-action after drain")

    // MBINIT.REPAIRMB degraded lane tri-state, track & no-action
    covr_repairmb_0_7_degrade_z  : cover  property (p_repairmb_0_7_degrade_tristate);
    asrt_repairmb_0_7_degrade_z  : assert property (p_repairmb_0_7_degrade_tristate)
        else `uvm_error("SVA_REPAIRMB", "o_data_out[15:8] must be Z for DEGRADE_TO_0_7_LANES")

    covr_repairmb_8_15_degrade_z : cover  property (p_repairmb_8_15_degrade_tristate);
    asrt_repairmb_8_15_degrade_z : assert property (p_repairmb_8_15_degrade_tristate)
        else `uvm_error("SVA_REPAIRMB", "o_data_out[7:0] must be Z for DEGRADE_TO_8_15_LANES")

    covr_repairmb_0_3_degrade_z  : cover  property (p_repairmb_0_3_degrade_tristate);
    asrt_repairmb_0_3_degrade_z  : assert property (p_repairmb_0_3_degrade_tristate)
        else `uvm_error("SVA_REPAIRMB", "o_data_out[15:4] must be Z for DEGRADE_TO_0_3_LANES")

    covr_repairmb_4_7_degrade_z  : cover  property (p_repairmb_4_7_degrade_tristate);
    asrt_repairmb_4_7_degrade_z  : assert property (p_repairmb_4_7_degrade_tristate)
        else `uvm_error("SVA_REPAIRMB", "o_data_out[15:8] and [3:0] must be Z for DEGRADE_TO_4_7_LANES")

    covr_repairmb_track_low      : cover  property (p_repairmb_track_low);
    asrt_repairmb_track_low      : assert property (p_repairmb_track_low)
        else `uvm_error("SVA_REPAIRMB", "o_track must be low during REPAIRMB eye pattern")

    covr_repairmb_no_act_ctrl    : cover  property (p_repairmb_no_action_ctrl_low);
    asrt_repairmb_no_act_ctrl    : assert property (p_repairmb_no_action_ctrl_low)
        else `uvm_error("SVA_REPAIRMB", "o_clk_p, o_track, and o_valid must be low in REPAIRMB no-action")

    covr_repairmb_no_act_data    : cover  property (p_repairmb_no_action_data_low);
    asrt_repairmb_no_act_data    : assert property (p_repairmb_no_action_data_low)
        else `uvm_error("SVA_REPAIRMB", "o_data_out must be low (active) / Z (degraded) in REPAIRMB no-action")

    // MBTRAIN.VALVREF
    covr_valvref_data_trk_low    : cover  property (p_valvref_data_track_low);
    asrt_valvref_data_trk_low    : assert property (p_valvref_data_track_low)
        else `uvm_error("SVA_VALVREF", "o_track and active o_data_out must be low in VALVREF")

    covr_valvref_no_action       : cover  property (p_valvref_no_action_enc);
    asrt_valvref_no_action       : assert property (p_valvref_no_action_enc)
        else `uvm_error("SVA_VALVREF", "o_clk_p must be low in VALVREF no-action")

    // MBTRAIN.RXCLKCAL
    covr_rxclkcal_data_val_low   : cover  property (p_rxclkcal_data_val_low);
    asrt_rxclkcal_data_val_low   : assert property (p_rxclkcal_data_val_low)
        else `uvm_error("SVA_RXCLKCAL", "o_valid and active o_data_out must be low in RXCLKCAL")

    // MBTRAIN.VALTRAINCENTER / VALTRAINVREF
    covr_valtrain_data_trk_low   : cover  property (p_valtrain_data_track_low);
    asrt_valtrain_data_trk_low   : assert property (p_valtrain_data_track_low)
        else `uvm_error("SVA_VALTRAIN", "o_track and active o_data_out must be low in VALTRAINCENTER/VALTRAINVREF")

    covr_valtrain_no_action      : cover  property (p_valtrain_no_action_enc);
    asrt_valtrain_no_action      : assert property (p_valtrain_no_action_enc)
        else `uvm_error("SVA_VALTRAIN", "o_clk_p must be low in VALTRAINCENTER/VALTRAINVREF no-action")

    // MBTRAIN DATAVREF / DTC1 / DTC2 / DATATRAINVREF / RXDESKEW / LINKSPEED
    covr_mbtrain_track_low       : cover  property (p_mbtrain_track_low);
    asrt_mbtrain_track_low       : assert property (p_mbtrain_track_low)
        else `uvm_error("SVA_MBTRAIN", "o_track must be low during MBTRAIN data eye patterns")

    covr_mbtrain_no_eye_ctrl     : cover  property (p_mbtrain_not_in_eyePat_ctrl_low);
    asrt_mbtrain_no_eye_ctrl     : assert property (p_mbtrain_not_in_eyePat_ctrl_low)
        else `uvm_error("SVA_MBTRAIN", "o_clk_p, o_track, and o_valid must be low outside eye pattern in MBTRAIN")

    covr_mbtrain_no_eye_data     : cover  property (p_mbtrain_not_in_eyePat_data_low);
    asrt_mbtrain_no_eye_data     : assert property (p_mbtrain_not_in_eyePat_data_low)
        else `uvm_error("SVA_MBTRAIN", "o_data_out must be low (active) / Z (degraded) outside eye pattern in MBTRAIN")

    // PHYRETRAIN
    covr_phyretrain_act_data     : cover  property (p_phyretrain_from_active_data_low);
    asrt_phyretrain_act_data     : assert property (p_phyretrain_from_active_data_low)
        else `uvm_error("SVA_PHYRETRAIN", "o_data_out must be low (active) / Z (degraded) in PHYRETRAIN after ACTIVE drain")

    covr_phyretrain_ctrl_low     : cover  property (p_phyretrain_ctrl_low);
    asrt_phyretrain_ctrl_low     : assert property (p_phyretrain_ctrl_low)
        else `uvm_error("SVA_PHYRETRAIN", "o_clk_p, o_track, and o_valid must be low in PHYRETRAIN")

endmodule