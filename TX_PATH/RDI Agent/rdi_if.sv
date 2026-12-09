//----------------------------------------------------------------------
// Drive the stimulus 20% of the CYCLE time after posedge clk
//----------------------------------------------------------------------
`include "CYCLE.sv"
`define Tdrive_rdi #(0.2*(`CYCLE_16G * 64))

interface rdi_if #(
  parameter int pRDI_IN_WIDTH = 2048
)
(
  input i_clk_l
);
  // Reset
  // logic i_reset;

  //clks and handshake signals
  logic                     i_lp_irdy;
  logic                     i_lp_valid;
  logic [2:0]               i_lane_map_code;
  logic                     o_pl_trdy;

  // Data
  logic [pRDI_IN_WIDTH-1:0] i_lp_data;

  // logic [   pNUM_LANES-1:0] o_data_out;
  // logic                     o_clk_p;
  // logic                     o_clk_n;
  // logic                     o_track;
  // logic                     o_valid;

  clocking drv_cb @(posedge i_clk_l);
    default input #1step output `Tdrive_rdi;
    output i_lp_irdy,i_lp_valid,i_lp_data,i_lane_map_code;
    input o_pl_trdy;
  endclocking

  clocking mon_cb@(posedge i_clk_l);
    default input #1step;
    input i_lp_irdy,i_lp_valid,i_lp_data,i_lane_map_code,o_pl_trdy;
  endclocking
  
endinterface