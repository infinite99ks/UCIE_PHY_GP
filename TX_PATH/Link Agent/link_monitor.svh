//----------------------------------------------------------------------
// This File: link_monitor.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class link_monitor extends uvm_monitor;
	`uvm_component_utils(link_monitor)

	virtual link_if vif;

	uvm_analysis_port #(link_seq_item) ap;

	function new (string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		ap = new("ap", this);
	endfunction

	task run_phase(uvm_phase phase);
		link_seq_item tr;
		//---------------------------------------
		forever begin
		sample_dut(tr);
		ap.write(tr);
		end
	endtask


	task sample_dut (output link_seq_item tr);
		link_seq_item t;
		t = link_seq_item::type_id::create("t");
		//---------------------------------------------
		// Assumption is that sample_dut() is already
		// sync-ed to posedge clk
		// Sample DUT inputs now (on posedge clk)
		//---------------------------------------------
		
		// group 64 bits together to match speed of write calls between link monitor and ltsm monitor
		for (int cyc = 0; cyc < link_seq_item::pNUM_CYCLES; cyc++) begin
			@vif.cb1;                // @(posedge vif.clk);
			//---------------------------------------------
			// IF async-reset, Re-test async vif.rst_n and 
			// re-assign t.rst_n if vif.rst_n is now low
			//---------------------------------------------
			//if (!vif.rst_n) t.rst_n = '0;
			//---------------------------------------------
			// Sample DUT outputs #1step before posedge clk.
			// Uses clocking block timing for #1step
			//---------------------------------------------
			t.o_data_out[cyc] = vif.cb1.o_data_out;
			t.o_clk_n[cyc]    = vif.cb1.o_clk_n;
			t.o_clk_p[cyc]    = vif.cb1.o_clk_p;
			t.o_track[cyc]    = vif.cb1.o_track;
			t.o_valid[cyc]    = vif.cb1.o_valid;
			t.o_tx_done[cyc]  = vif.cb1.o_tx_done;
		end
		//---------------------------------------------
		// Copy sampled signals to output tr
		//---------------------------------------------
		tr      = t;
		`uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
	endtask
endclass
