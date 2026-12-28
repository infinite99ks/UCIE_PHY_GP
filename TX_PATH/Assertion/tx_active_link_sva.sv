`include "uvm_macros.svh"

module tx_active_link_sva #(
    parameter int pNUM_LANES = 16
) (
    input logic                  i_clk_l,
    input logic                  i_dclk,
    input logic                  i_reset,
    input logic [8:0]            i_tx_encoding,
    input logic [2:0]            i_lane_map_code,
    input logic                  i_lp_valid,
    input logic                  i_lp_irdy,
    input logic                  o_pl_trdy,
    input logic                  o_valid,
    input logic [pNUM_LANES-1:0] o_data_out,
    input logic                  no_data
);

    import uvm_pkg::*;
    import ltsm_shared_pkg::*;

    wire in_active = (ltsm_encodings_e'(i_tx_encoding) == ENC_ACTIVE);

    // Helper function: Returns 1 when all enabled physical lanes for map_code hold known 0/1 (ignores degraded Z lanes)
    function automatic bit enabled_lanes_known(
        logic [pNUM_LANES-1:0] data,
        logic [2:0]            map_code
    );
        case (ltsm_map_encodings_e'(map_code))
            DEGRADE_TO_0_15_LANES: return !$isunknown(data[15:0]);
            DEGRADE_TO_0_7_LANES : return !$isunknown(data[7:0]);
            DEGRADE_TO_8_15_LANES: return !$isunknown(data[15:8]);
            DEGRADE_TO_0_3_LANES : return !$isunknown(data[3:0]);
            DEGRADE_TO_4_7_LANES : return !$isunknown(data[7:4]);
            default              : return 1'b1; // unsupported map code -> skip here
        endcase
    endfunction

    function automatic bit enabled_lanes_idle(
        logic [pNUM_LANES-1:0] data,
        logic [2:0]            map_code
    );
        case (ltsm_map_encodings_e'(map_code))
            DEGRADE_TO_0_15_LANES: return (data[15:0] === 16'd0);
            DEGRADE_TO_0_7_LANES : return (data[7:0]  === 8'd0);
            DEGRADE_TO_8_15_LANES: return (data[15:8] === 8'd0);
            DEGRADE_TO_0_3_LANES : return (data[3:0]  === 4'd0);
            DEGRADE_TO_4_7_LANES : return (data[7:4]  === 4'd0);
            default              : return 1'b1; // unsupported map code -> skip here
        endcase
    endfunction

    function automatic bit unmapped_lanes(
        logic [pNUM_LANES-1:0] data,
        logic [2:0]            map_code
    );
        case (ltsm_map_encodings_e'(map_code))
            DEGRADE_TO_0_7_LANES : return (data[15:8] === 8'bz);
            DEGRADE_TO_8_15_LANES: return (data[7:0]  === 8'bz);
            DEGRADE_TO_0_3_LANES : return (data[15:4] === 12'bz);
            DEGRADE_TO_4_7_LANES : return ({data[15:8], data[3:0]} === 12'bz);
            default              : return 1'b1; // unsupported map code -> skip here
        endcase
    endfunction

    //==========================================================================
    // TX-IO-14: Burst start & unknown-value check on enabled lanes
    //==========================================================================

    // First bit right after true idle (>=5 low cycles -> o_valid rises) must be known on enabled lanes
    property p_burst_start;
        @(posedge i_dclk) disable iff (i_reset)
        (in_active && (o_valid === 1'b0))[*5] ##1 (in_active && (o_valid === 1'b1))
            |-> enabled_lanes_known(o_data_out, i_lane_map_code);
    endproperty

    // All 8 beats of every 1111_0000 data frame (4 valid=1 + 4 valid=0) must stay free of X/Z
    property p_no_x;
        @(posedge i_dclk) disable iff (i_reset)
        (in_active && $rose(o_valid))
            |-> enabled_lanes_known(o_data_out, i_lane_map_code)[*8];
    endproperty

    no_xz_on_data_at_burst_start : assert property (p_burst_start)
        else `uvm_error("SVA_burst_start",
            $sformatf("X/Z at burst start after idle: map=%03b o_data_out=%4h",
                      $sampled(i_lane_map_code), $sampled(o_data_out)))
    covr_no_xz_on_data_at_burst_start : cover property (p_burst_start);

    no_xz_on_active_flit : assert property (p_no_x)
        else `uvm_error("SVA_active_flit",
            $sformatf("X/Z on enabled lanes during active frame: map=%03b o_data_out=%4h",
                      $sampled(i_lane_map_code), $sampled(o_data_out)))
    covr_no_xz_on_active_flit : cover property (p_no_x);


    //==========================================================================
    // TX-IO-16: Flit Pipeline Latency
    //==========================================================================
    // Track true idle on i_dclk (>= 5 low o_valid beats -> not mid-flit)
    int idle_dclk_cnt;
    always_ff @(posedge i_dclk or posedge i_reset) begin
        if (i_reset)
            idle_dclk_cnt <= 0;
        else if (o_valid === 1'b1)
            idle_dclk_cnt <= 0;
        else if (idle_dclk_cnt < 5)
            idle_dclk_cnt <= idle_dclk_cnt + 1;
    end

    wire link_truly_idle = (idle_dclk_cnt >= 5) && (o_valid === 1'b0);
    wire legal_map       = (i_lane_map_code inside {3'b001, 3'b010, 3'b011, 3'b100, 3'b101});
    wire degraded_map    = (i_lane_map_code inside {3'b001, 3'b010, 3'b100, 3'b101});

    // 1 i_clk_l (64 i_dclk) + FIFO 2-FF CDC (2 i_dclk) + o_empty FF (1 i_dclk) + 
    // ser/valid FF() (2 i_dclk for halfrate and 1 i_dclk for quad) ≈ 69-70 i_dclk (+3-4 cycles margin for Dut  Wrapper and enable latch in clk_valid_pattern_gen)
    property p_latency;
        disable iff (i_reset)
        @(posedge i_clk_l)
        (in_active && legal_map && link_truly_idle &&
         i_lp_irdy && i_lp_valid && o_pl_trdy)
            |=> @(posedge i_dclk) (o_valid === 1'b0)[*65:73] ##1 (o_valid === 1'b1);
    endproperty

    pipeline_latency : assert property (p_latency)
        else `uvm_error("SVA_Pipeline_Latency",
            $sformatf("Flit pipeline latency out of range [66..74] i_dclk: map=%03b o_valid=%b",
                      $sampled(i_lane_map_code), $sampled(o_valid)))
    covr_p_latency : cover property (p_latency);


    //==========================================================================
    // TX-PATH-43: Enabled data lanes = 0 at idle
    //==========================================================================
    property idle_en_data_lanes;
        @(posedge i_dclk) disable iff(i_reset)
        (in_active && link_truly_idle)
            |-> enabled_lanes_idle(o_data_out, i_lane_map_code);
    endproperty

    asrt_idle_en_data_lanes : assert property (idle_en_data_lanes)
        else `uvm_error("SVA_en_idle_data_lanes",
            $sformatf("Enabled lanes not 0 during ACTIVE idle: map=%03b o_data_out=%4h",
                      $sampled(i_lane_map_code), $sampled(o_data_out)))
    covr_idle_en_data_lanes : cover property (idle_en_data_lanes);


    //==========================================================================
    // TX-PATH-44: unmapped data lanes are tri-stated
    //==========================================================================

    property unmapped_lanes_tri_stated;
        @(posedge i_dclk) disable iff (i_reset)
        (in_active && degraded_map) |-> unmapped_lanes(o_data_out, i_lane_map_code);
    endproperty

    asrt_unmapped_lanes_tri_stated : assert property (unmapped_lanes_tri_stated)
        else `uvm_error("SVA_unmapped_lanes_tri_stated",
            $sformatf("Unmapped lanes not Hi-Z in ACTIVE: map=%03b o_data_out=%4h",
                      $sampled(i_lane_map_code), $sampled(o_data_out)))
    covr_unmapped_lanes_tri_stated : cover property (unmapped_lanes_tri_stated);

    //==========================================================================
    // TX-PATH-46: Active valid lane framing
    //==========================================================================

    property active_valid_framing;
        @(posedge i_dclk) disable iff (i_reset)
        in_active |-> if ($rose(o_valid))
                          (o_valid === 1'b1)[*4] ##1 (o_valid === 1'b0)[*4]
                      else if (no_data === 1'b1)
                          (o_valid === 1'b0)
                      else
                          !$isunknown(o_valid);
    endproperty

    asrt_active_valid_framing : assert property (active_valid_framing)
        else `uvm_error("SVA_active_valid_framing",
            $sformatf("o_valid failed framing/idle check in ACTIVE: no_data=%b o_valid=%b",
                      $sampled(no_data), $sampled(o_valid)))
    covr_active_valid_framing : cover property (active_valid_framing);
    
                       

endmodule
