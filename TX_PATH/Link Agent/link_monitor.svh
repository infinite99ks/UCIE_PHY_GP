//----------------------------------------------------------------------
// This File: link_monitor.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class link_monitor extends uvm_monitor;
	`uvm_component_utils(link_monitor)

	virtual link_if link_vif;
	virtual ltsm_if ltsm_vif;
	ltsm_encodings_e cur_enc;
	ltsm_encodings_e prev_enc = ENC_RESET;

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
		bit bit0_sampled = 1'b0;
		t = link_seq_item::type_id::create("t");
		
		cur_enc = ltsm_encodings_e'(ltsm_vif.i_tx_encoding);
		//---------------------------------------------
		// Assumption is that sample_dut() is already
		// sync-ed to posedge clk
		// Sample DUT inputs now (on posedge clk)
		//---------------------------------------------
		// absorb startup latency only when entering new pattern state
		if (cur_enc != prev_enc) begin
			case (cur_enc)
				ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
					do begin
						@link_vif.cb1;
					end 
					while ((link_vif.cb1.o_clk_p !== 1'b1) && 
							(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == cur_enc) &&
							!ltsm_vif.reset);
					bit0_sampled = 1'b1;
				end

				ENC_MBINIT_REPAIRVAL_PAT_GEN,
				ENC_MBINIT_REVERSAL_PER_LANE,
				ENC_TX_EYE_PAT_GEN,
				ENC_RX_EYE_PAT_GEN: begin
					do begin
						@link_vif.cb1;
					end while ((link_vif.cb1.o_valid !== 1'b1) &&
							(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == cur_enc) &&
							!ltsm_vif.reset);
					bit0_sampled = 1'b1;
				end

				default: begin
					// Non-pattern states (RESET, idle, impedance check): sample immediately
					bit0_sampled = 1'b0;
				end
			endcase

			prev_enc = cur_enc;
		end

		// group 64 bits together to match speed of write calls between link monitor and ltsm monitor
		for (int cyc = link_seq_item::pNUM_CYCLES - 1; cyc >= 0; cyc--) begin
			// avoid re waiting for a clock edge on the first bit in pattern state
			// we already waited in latency absorbtion
			if(!( cyc == 63 && bit0_sampled))
				@link_vif.cb1;                // @(posedge link_vif.clk);
			//---------------------------------------------
			// IF async-reset, Re-test async link_vif.rst_n and 
			// re-assign t.rst_n if link_vif.rst_n is now low
			//---------------------------------------------
			//if (!link_vif.rst_n) t.rst_n = '0;
			//---------------------------------------------
			// Sample DUT outputs #1step before posedge clk.
			// Uses clocking block timing for #1step
			//---------------------------------------------
			t.o_data_out[cyc] = link_vif.cb1.o_data_out;
			t.o_clk_n[cyc]    = link_vif.cb1.o_clk_n;
			t.o_clk_p[cyc]    = link_vif.cb1.o_clk_p;
			t.o_track[cyc]    = link_vif.cb1.o_track;
			t.o_valid[cyc]    = link_vif.cb1.o_valid;
			t.o_tx_done[cyc]  = link_vif.cb1.o_tx_done;
			t.i_reset[cyc] 	  = ltsm_vif.reset;
			t.in_active[cyc]  = (ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == ENC_ACTIVE);
		end
		//---------------------------------------------
		// Copy sampled signals to output tr
		//---------------------------------------------
		tr      = t;
		`uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
	endtask
endclass
