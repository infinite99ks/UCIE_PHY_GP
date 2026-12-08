//----------------------------------------------------------------------
// This File: dut_if.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// Drive the stimulus 20% of the CYCLE time after posedge clk
//----------------------------------------------------------------------
`include "CYCLE.sv"
`define Tdrive #(0.2*`CYCLE)

interface link_if #(parameter int pNUM_LANES    = 16) (input i_dclk) ;
    output logic [pNUM_LANES-1:0]     o_data_out;
    output logic                      o_clk_p;
    output logic                      o_clk_n;
    output logic                      o_track;
    output logic                      o_valid;

	clocking cb1 @(posedge i_dclk);
		default input #1step output `Tdrive;
		input  o_data_out;
		input  o_clk_p;
		input  o_clk_n;
		input  o_track;
		input  o_valid;
	endclocking
endinterface
