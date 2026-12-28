//----------------------------------------------------------------------
// This File: link_seq_item.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//
// Includes do_copy() / do_compare() templated version of transaction
//----------------------------------------------------------------------

class link_seq_item extends uvm_sequence_item; 
	`uvm_object_utils(link_seq_item)
	localparam int pNUM_LANES  = 16;
	localparam int pNUM_CYCLES = 64; // 64 i_dclk UIs = 1 i_clk_l cycle

	//packed 64cycle arrays
	//cyc (0:63) selects the i_dclk UI within the i_clk_l window
	//o_data_out[cyc] is the 16-lane vector [15:0] at cycle 'cyc'
	//o_data_out[cyc][lane] is 1 bit on lane (choose from 0:15) at cycle 'cyc'
	logic [pNUM_CYCLES-1:0][pNUM_LANES-1:0] o_data_out;
	logic [pNUM_CYCLES-1:0]                 o_clk_p;
	logic [pNUM_CYCLES-1:0]                 o_clk_n;
	logic [pNUM_CYCLES-1:0]                 o_track;
	logic [pNUM_CYCLES-1:0]                 o_valid;
	logic [pNUM_CYCLES-1:0]                 o_tx_done;
	logic [pNUM_CYCLES-1:0] 				i_reset;
	logic [pNUM_CYCLES-1:0] 				in_active;
	bit 									is_dummy;
	int 									valid_beats = pNUM_CYCLES;

	function new (string name="link_seq_item");
		super.new(name);
	endfunction

	// Helper: extract the 64-bit serialized word for a single lane (bit 0 = cyc 0)
	function logic [pNUM_CYCLES-1:0] get_lane_word(int lane);
		logic [pNUM_CYCLES-1:0] word;
		for (int cyc = 0; cyc < pNUM_CYCLES; cyc++) begin
			word[cyc] = o_data_out[cyc][lane];
		end
		return word;
	endfunction

	// Helper: write a 64-bit serialized word onto a single lane (bit 0 = cyc 0)
	function void set_lane_word(int lane, logic [pNUM_CYCLES-1:0] word);
		for (int cyc = 0; cyc < pNUM_CYCLES; cyc++) begin
			o_data_out[cyc][lane] = word[cyc];
		end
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

		i_reset     = tr.i_reset;
		in_active     = tr.in_active;
		is_dummy     = tr.is_dummy;
		valid_beats  = tr.valid_beats;
	endfunction

	function bit do_compare(uvm_object rhs, uvm_comparer comparer);
		link_seq_item tr;
		bit    eq;
		int    n;
		bit    data_mismatch, valid_mismatch, done_mismatch;
		// bit clk_p_mismatch, clk_n_mismatch, track_mismatch;
		if(!$cast(tr, rhs)) `uvm_fatal("link_seq_item", "ILLEGAL do_compare() cast")
		eq  = super.do_compare(rhs, comparer);
		n   = (valid_beats < tr.valid_beats) ? valid_beats : tr.valid_beats;

		for (int cyc = 0; cyc < n; cyc++) begin
			if (o_data_out[cyc] !== tr.o_data_out[cyc]) data_mismatch  = 1'b1;
			// if (o_clk_n[cyc]    !== tr.o_clk_n[cyc])    clk_n_mismatch = 1'b1;
			// if (o_clk_p[cyc]    !== tr.o_clk_p[cyc])    clk_p_mismatch = 1'b1;
			// if (o_track[cyc]    !== tr.o_track[cyc])    track_mismatch = 1'b1;
			if (o_valid[cyc]    !== tr.o_valid[cyc])    valid_mismatch = 1'b1;
			if (o_tx_done[cyc]  !== tr.o_tx_done[cyc])  done_mismatch  = 1'b1;
		end

		if (data_mismatch) begin
			string lanes = "";
			eq = 0;
			for (int l = 0; l < pNUM_LANES; l++) begin
				for (int cyc = 0; cyc < n; cyc++) begin
					if (o_data_out[cyc][l] !== tr.o_data_out[cyc][l]) begin
						lanes = (lanes == "") ? $sformatf("%0d", l) : $sformatf("%s,%0d", lanes, l);
						break;
					end
				end
			end
			comparer.miscompares = {comparer.miscompares, "o_data_out[lanes:", lanes, "] "};
		end
		// if (clk_n_mismatch) begin eq = 0; comparer.miscompares = {comparer.miscompares, "o_clk_n "}; end
		// if (clk_p_mismatch) begin eq = 0; comparer.miscompares = {comparer.miscompares, "o_clk_p "}; end
		// if (track_mismatch) begin eq = 0; comparer.miscompares = {comparer.miscompares, "o_track "}; end
		if (valid_mismatch) begin eq = 0; comparer.miscompares = {comparer.miscompares, "o_valid "}; end
		if (done_mismatch)  begin eq = 0; comparer.miscompares = {comparer.miscompares, "o_tx_done "}; end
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
		return($sformatf("o_clk_p=%016h  o_clk_n=%016h  o_track=%016h  o_valid=%016h  o_tx_done=%016h  data[0]=%04h  data[63]=%04h",
							o_clk_p, o_clk_n, o_track, o_valid, o_tx_done, o_data_out[0], o_data_out[pNUM_CYCLES-1]));
	endfunction

	virtual function string convert2string();
		return({input2string(), "  ", output2string()});
	endfunction
endclass
