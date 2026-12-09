//----------------------------------------------------------------------
// This File: dut_if.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// Drive the stimulus 20% of the CYCLE time after posedge clk
//----------------------------------------------------------------------
`include "CYCLE.sv"
`define Tdrive_link #(0.2*`CYCLE_16G)

interface link_if #(parameter int pNUM_LANES    = 16) (input i_dclk) ;
	logic [pNUM_LANES-1:0]     o_data_out;
	logic                      o_clk_p;
	logic                      o_clk_n;
	logic                      o_track;
	logic                      o_valid;
	logic 					   o_tx_done;

	clocking cb1 @(posedge i_dclk);
		default input #1step output `Tdrive_link;
		input  o_data_out;
		input  o_clk_p;
		input  o_clk_n;
		input  o_track;
		input  o_valid;
		input  o_tx_done;
	endclocking
endinterface
