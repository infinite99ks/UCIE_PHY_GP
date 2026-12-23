`include "uvm_macros.svh"
module tx_rdi_sva (
    input logic i_clk_l,
    input logic i_reset,
    input logic [2:0] i_lane_map_code,
    input logic i_lp_irdy,
    input logic i_lp_valid,
    input logic o_pl_trdy,
    input logic [8:0] i_tx_encoding
);
  import uvm_pkg::*;
  import ltsm_shared_pkg::*;

  wire in_active = (ltsm_encodings_e'(i_tx_encoding) == ENC_ACTIVE);
  wire flit_accepted = in_active && i_lp_irdy && i_lp_valid && o_pl_trdy;
  wire illegal_map = (i_lane_map_code inside {3'b000, 3'b110, 3'b111});
  wire [2:0] lane_mode = {
    i_lane_map_code == DEGRADE_TO_0_15_LANES,
    i_lane_map_code inside {DEGRADE_TO_8_15_LANES, DEGRADE_TO_0_7_LANES},
    i_lane_map_code inside {DEGRADE_TO_0_3_LANES, DEGRADE_TO_4_7_LANES}
  };
  property flit_acceptance;
    @(posedge i_clk_l) disable iff (i_reset || !in_active) $fell(
        o_pl_trdy
    ) |-> $past(
        (flit_accepted && !illegal_map && in_active)
    );
  endproperty

  property trdy_low;
    @(posedge i_clk_l) disable iff (i_reset) (i_tx_encoding != ENC_ACTIVE) |-> !o_pl_trdy;
  endproperty

  property trdy_low_time(mode, low_cycles);
    @(posedge i_clk_l) disable iff (i_reset||!in_active)
   (mode&&flit_accepted)|=> (o_pl_trdy==1'b0)[*low_cycles]##1 o_pl_trdy;
  endproperty

  property illegal_codes;
    @(posedge i_clk_l) disable iff (i_reset || !in_active) illegal_map |-> !o_pl_trdy;
  endproperty

  ///////////////////////////////////////////////////////////////////////////////////
  // COVER AND ASSERT PROPERTIES
  ///////////////////////////////////////////////////////////////////////////////////

  // TX-IO-01: Flit acceptance condition
  covr_flit_acceptance : cover  property (flit_acceptance);
  asrt_flit_acceptance : assert property (flit_acceptance)
    else `uvm_error("SVA_RDI", "TX-IO-01: o_pl_trdy fell without a valid (irdy && valid && trdy) acceptance on the previous cycle")

  // TX-IO-02: o_pl_trdy low outside ACTIVE
  covr_trdy_low : cover  property (trdy_low);
  asrt_trdy_low : assert property (trdy_low)
    else `uvm_error("SVA_RDI", "TX-IO-02: o_pl_trdy was high outside ENC_ACTIVE")

  // TX-IO-03: o_pl_trdy low duration after accepted flit (x16=2, x8=4, x4=8)
  covr_trdy_low_x16 : cover  property (trdy_low_time(lane_mode[2], 2));
  asrt_trdy_low_x16 : assert property (trdy_low_time(lane_mode[2], 2))
    else `uvm_error("SVA_RDI", "TX-IO-03: x16 mode did not hold o_pl_trdy low for 2 cycles then return high")

  covr_trdy_low_x8 : cover  property (trdy_low_time(lane_mode[1], 4));
  asrt_trdy_low_x8 : assert property (trdy_low_time(lane_mode[1], 4))
    else `uvm_error("SVA_RDI", "TX-IO-03: x8 mode did not hold o_pl_trdy low for 4 cycles then return high")

  covr_trdy_low_x4 : cover  property (trdy_low_time(lane_mode[0], 8));
  asrt_trdy_low_x4 : assert property (trdy_low_time(lane_mode[0], 8))
    else `uvm_error("SVA_RDI", "TX-IO-03: x4 mode did not hold o_pl_trdy low for 8 cycles then return high")

  // TX-IO-13: Unsupported lane map codes in ACTIVE
  covr_illegal_codes : cover  property (illegal_codes);
  asrt_illegal_codes : assert property (illegal_codes)
    else `uvm_error("SVA_RDI", "TX-IO-13: o_pl_trdy was high in ACTIVE with an illegal lane_map_code (000/110/111)")

endmodule
