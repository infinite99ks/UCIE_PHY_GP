//----------------------------------------------------------------------
// This File: link_seq_item.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//
// Includes do_copy() / do_compare() templated version of transaction
//----------------------------------------------------------------------

class link_seq_item extends uvm_sequence_item; 
	`uvm_object_utils(link_seq_item)
	localparam int pNUM_LANES = 16;
	logic [pNUM_LANES-1:0]     o_data_out;
	logic                      o_clk_p;
	logic                      o_clk_n;
	logic                      o_track;
	logic                      o_valid;
	logic 					   o_tx_done;

	function new (string name="link_seq_item");
		super.new(name);
	endfunction

	function void do_copy(uvm_object rhs);
		link_seq_item tr;
		if(!$cast(tr, rhs)) `uvm_fatal("link_seq_item", "ILLEGAL do_copy() cast")
		super.do_copy(rhs);
		o_data_out  = tr.o_data_out;
		o_clk_n     = tr.o_clk_n;
		o_clk_p     = tr.o_clk_p;
		o_track     = tr.o_track;
		o_valid     = tr.o_valid;
		o_tx_done   = tr.o_tx_done;
	endfunction

	function bit do_compare(uvm_object rhs, uvm_comparer comparer);
		link_seq_item tr;
		bit    eq;
		if(!$cast(tr, rhs)) `uvm_fatal("link_seq_item", "ILLEGAL do_compare() cast")
		eq  = super.do_compare(rhs, comparer);
		eq &= ( o_data_out === tr.o_data_out &&
				o_clk_n    === tr.o_clk_n &&
				o_clk_p    === tr.o_clk_p &&
				o_track    === tr.o_track &&
				o_valid    === tr.o_valid &&
				o_tx_done  === tr.o_tx_done);
		return(eq);
	endfunction

	function bit do_deep_compare(uvm_object rhs, uvm_comparer comparer);
		link_seq_item tr;
		bit    eq;
		if(!$cast(tr, rhs)) `uvm_fatal("link_seq_item", "ILLEGAL do_compare() cast")
		eq  = super.do_compare(rhs, comparer);
		eq &= ( o_data_out === tr.o_data_out &&
				o_clk_n    === tr.o_clk_n &&
				o_clk_p    === tr.o_clk_p &&
				o_track    === tr.o_track &&
				o_valid    === tr.o_valid &&
				o_tx_done  === tr.o_tx_done);
		return(eq);
	endfunction

	function void do_print(uvm_printer printer);
		$display("\n\n\t\t*** print() and sprint() are not implemented ",
						 "for this transaction type ***\n\n");
	endfunction

	virtual function string input2string();
		return($sformatf(""));
	endfunction

	virtual function string output2string();
		return($sformatf("o_data_out=%4h  o_clk_n=%b  o_clk_p=%b  o_track=%b  o_valid=%b", 
							o_data_out, o_clk_n, o_clk_p, o_track, o_valid));
	endfunction

	virtual function string convert2string();
		return({input2string(), "  ", output2string()});
	endfunction
endclass
