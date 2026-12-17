`include "uvm_macros.svh"

module tx_assertions #(
    parameter int pNUM_LANES = 16
) (
    input logic                  i_clk_l,
    input logic                  i_dclk,
    input logic                  i_reset,
    input logic [8:0]            i_tx_encoding,
    input logic                  i_halfrate,
    input logic                  o_clk_p,
    input logic                  o_clk_n,
    input logic                  o_track,
    input logic                  o_tx_done,
    input logic                  o_valid,
    input logic [15:0]           o_data_out,   
    // Internal tx_path signal (accessible via bind!)
    input logic [pNUM_LANES-1:0] enable_lfsr
);

    import uvm_pkg::*;
    import ltsm_shared_pkg::*;

    //--------------
    // helper flags
    //--------------

    ltsm_encodings_e parent_main_state;
    always_ff @(posedge i_clk_l or posedge i_reset) begin
        if (i_reset)
            parent_main_state <= ENC_RESET;
        else if ((i_tx_encoding[8:7] != 2'b11) && (i_tx_encoding[2:0] == 3'b000))
            parent_main_state <= ltsm_encodings_e'(i_tx_encoding);
    end

    wire in_repairclk    = (ltsm_encodings_e'(i_tx_encoding) == ENC_MBINIT_REPAIRCLK_PAT_GEN);
    wire in_repairval    = (ltsm_encodings_e'(i_tx_encoding) == ENC_MBINIT_REPAIRVAL_PAT_GEN);
    wire in_reversal_pat = (ltsm_encodings_e'(i_tx_encoding) == ENC_MBINIT_REVERSAL_PER_LANE);
    wire in_eye_pat      = (ltsm_encodings_e'(i_tx_encoding) == ENC_TX_EYE_PAT_GEN) ||
                            (ltsm_encodings_e'(i_tx_encoding) == ENC_RX_EYE_PAT_GEN);
    wire in_active       = (ltsm_encodings_e'(i_tx_encoding) == ENC_ACTIVE);
    wire in_per_lane_pat = (in_reversal_pat || (parent_main_state == ENC_MBINIT_REPAIRMB && in_eye_pat));

    wire in_fwd_clk_cont = in_repairval || in_reversal_pat || in_eye_pat || in_active;
    wire in_any_clk_pat  = in_repairclk || in_fwd_clk_cont;
    // wire in_valid_framing_pat = 
    
    

    //---------------------
    // helper sequences 
    //---------------------
    // each period of clkp or clkn is 2 periods of clkd (2 ticks)
    // 16 alternating + 8low cycles sequence 
    sequence s_clk_repair_hr;
        ((o_clk_p === 1'b1 ##1 o_clk_p === 1'b0) [*16]) ##1 (o_clk_p === 1'b0)[*16];
    endsequence

    sequence s_valid_hr;
        (o_valid === 1'b1 ) [*4] ##1 (o_valid === 1'b0) [*4]; 
    endsequence

    //====================================
    // 0) General shared assertions amongst clock generation states
    //====================================
    // 1) clk_n complement check
    property p_clk_repair_clkn_hr;
        @(posedge i_dclk) disable iff (i_reset)
        (in_any_clk_pat && i_halfrate) |-> (o_clk_n === ~o_clk_p);
    endproperty

    // 2) track mirror clk_p check
    property p_clk_repair_track;
        @(posedge i_dclk) disable iff (i_reset)
        (in_any_clk_pat) |-> (o_clk_p === o_track);
    endproperty

    // 3) running clock startup check
    property p_clk_p_startup;
        @(posedge i_dclk) disable iff (i_reset)
        $rose(in_any_clk_pat) |-> (o_clk_p !== 1'b1)[*1:8] ##1 (o_clk_p === 1'b1);
    endproperty

    // 4) Continuous forwarded clock toggling (all non-REPAIRCLK clock states)
    property p_fwd_clk_hr;
        @(posedge i_dclk) disable iff (i_reset || !in_fwd_clk_cont)
        (in_fwd_clk_cont && i_halfrate && (o_clk_p === 1'b1)) // entry check
        |=> (o_clk_p === 1'b0) ##1 (o_clk_p === 1'b1);  // toggling check
    endproperty
    //====================================
    // 1) clock repair pattern (MBINIT.REPAIRCLK)
    //====================================

    // 1) startup delay latency check
    property p_clk_repair_startup_hr;
        @(posedge i_dclk) disable iff (i_reset)
        $rose(in_repairclk) |-> (!o_tx_done ) ##0 (o_clk_p !== 1'b1) [*1:8] ##1 (o_clk_p === 1'b1);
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
    
    //3) 128 iteration repeat check 
    property p_clk_repair_128_itr_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairclk) && i_halfrate) 
        |-> (o_clk_p !== 1'b1)[*1:8] 
        ##1 s_clk_repair_hr[*128];
    endproperty
    
    // 4) tx done rise check
    property p_clk_repair_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairclk) && i_halfrate) // entry trigger
            |->(!o_tx_done && (o_clk_p !== 1'b1))[*1:8] // absorb internal delay cycles
            ##1 (o_clk_p === 1'b1 && !o_tx_done) // anchor to get first pattern bit 
            ##1 (!o_tx_done) [*(128 * 48) - 1] // 128 iterations
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    //====================================
    // 2) valid pattern (MBINIT.REPAIRVAL)
    //====================================
    
    //1) startup latency check
    property p_val_repair_startup;
        @(posedge i_dclk) disable iff(i_reset)
        $rose(in_repairval) |-> (!o_tx_done) 
        ##0 (o_valid !== 1'b1)[*1:8] 
        ##1 (o_valid === 1'b1);
    endproperty

    //2) single iteration check
    property p_val_repair_1_itr;
        @(posedge i_dclk) disable iff(i_reset || !in_repairval)
        ((o_valid === 1'b0)
        ##1 (o_valid === 1'b1 && in_repairval && !o_tx_done)) 
        |-> s_valid_hr;
    endproperty

    //3) 128 iteration check
    property p_val_repair_128_itr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairval)) 
        |-> (o_valid !== 1'b1)[*1:8] 
        ##1 s_valid_hr[*128];
    endproperty

    // 4) tx done check
    property p_val_repair_tx_done_hr;
        @(posedge i_dclk) disable iff(i_reset)
        ($rose(in_repairval)) // entry trigger
            |->(!o_tx_done && (o_valid !== 1'b1))[*1:8] // absorb internal delay cycles
            ##1 (o_valid === 1'b1 && !o_tx_done) // anchor to start counting from first bit
            ##1 (!o_tx_done) [*(128 * 8) - 1] // 128 iterations (-1 to compensate the anchor cycle)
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
        ##1 (o_valid === 1'b1);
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
            ##1 (!o_tx_done) [*(128 * 16) - 1] // 128 iterations (-1 to compensate the anchor cycle) (-8 to comensate fifo cdc sync)
            ##[1:64] $rose(o_tx_done); // tx done rise in margin window
    endproperty

    // 4) Unscrambled check (LFSR must remain bypassed)
    property p_laneid_lfsr_bypass;
        @(posedge i_clk_l) disable iff (i_reset)
        in_per_lane_pat |-> (enable_lfsr == '0);
    endproperty


///////////////////////////////////////////////////////////////////////////////////
// COVER AND ASSERT PROPERTIES
/////////////////////////////////////////////////////////////////////////////////

    //0) shared
    covr_shared_clkn_hr : cover  property (p_clk_repair_clkn_hr);
    asrt_shared_clkn_hr : assert property (p_clk_repair_clkn_hr)
        else `uvm_error("SVA_CLK_SHARED", "Half-rate o_clk_n is not the complement of o_clk_p")

    covr_shared_track   : cover  property (p_clk_repair_track);
    asrt_shared_track   : assert property (p_clk_repair_track)
        else `uvm_error("SVA_CLK_SHARED", "o_track did not mirror o_clk_p")

    covr_shared_clk_start : cover  property (p_clk_p_startup);
    asrt_shared_clk_start : assert property (p_clk_p_startup)
        else `uvm_error("SVA_CLK_SHARED", "o_clk_p failed to start within 8 i_dclk cycles")

    covr_shared_fwd_clk_hr : cover  property (p_fwd_clk_hr);
    asrt_shared_fwd_clk_hr : assert property (p_fwd_clk_hr)
        else `uvm_error("SVA_CLK_SHARED", "Continuous half-rate forward clock stopped toggling")
    
    //1) repairclk
    ovr_repairclk_startup : cover  property (p_clk_repair_startup_hr);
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

    //2) val pattern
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

    // 3) Per lane id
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

endmodule