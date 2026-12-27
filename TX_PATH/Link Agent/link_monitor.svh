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

	bit shifted     = 1'b0;
	int dummy_count = 0;

	uvm_analysis_port #(link_seq_item) ap;

	function new (string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		ap = new("ap", this);
	endfunction

	function void send_dummy();
		link_seq_item dummy = link_seq_item::type_id::create("dummy");
		dummy.is_dummy = 1'b1;
		ap.write(dummy);
	endfunction

	task run_phase(uvm_phase phase);
		link_seq_item tr;
		@(posedge ltsm_vif.i_clk_l); // Active region of t0
		@link_vif.cb1;               // Observed region of t0 (0 ps: skips t0 so cyc=63 is t0+1 dclk)
		//---------------------------------------
		forever begin
		sample_dut(tr);
		ap.write(tr);
		end
	endtask

	task sample_dut (output link_seq_item tr);
		link_seq_item t = link_seq_item::type_id::create("t");

		// Wait for the 1st i_dclk edge of [t0, t1] (past Tdrive_ltsm = 12.5ps)
		// This edge IS cyc = 63, and ltsm_vif.i_tx_encoding already holds B.
		@link_vif.cb1;
		cur_enc = ltsm_encodings_e'(ltsm_vif.i_tx_encoding);

		if (cur_enc != prev_enc) begin
			absorb_latency(cur_enc);
			prev_enc = cur_enc;
		end

		// Group 64 i_dclk beats into 1 link_seq_item (cyc = 63 reuses the edge above)
		for (int cyc = link_seq_item::pNUM_CYCLES - 1; cyc >= 0; cyc--) begin
			if (cyc < (link_seq_item::pNUM_CYCLES - 1))
				@link_vif.cb1;

			t.o_data_out[cyc] = link_vif.cb1.o_data_out;
			t.o_clk_n[cyc]    = link_vif.cb1.o_clk_n;
			t.o_clk_p[cyc]    = link_vif.cb1.o_clk_p;
			t.o_track[cyc]    = link_vif.cb1.o_track;
			t.o_valid[cyc]    = link_vif.cb1.o_valid;
			t.o_tx_done[cyc]  = link_vif.cb1.o_tx_done;
			t.i_reset[cyc]    = ltsm_vif.reset;
			t.in_active[cyc]  = (ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == ENC_ACTIVE);
		end

		tr = t;
		`uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
	endtask

	task absorb_latency(inout ltsm_encodings_e enc);
		int skipped = 0;

		case (enc)
			ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
				while ((link_vif.cb1.o_clk_p !== 1'b1) &&
						(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == enc) &&
						!ltsm_vif.reset) begin
					skipped++;
					if (skipped == link_seq_item::pNUM_CYCLES) begin
						dummy_count++;
						skipped = 0;
					end
					@link_vif.cb1;
				end
				if (skipped > 0) shifted = 1'b1;
			end

			ENC_MBINIT_REPAIRVAL_PAT_GEN,
			ENC_MBINIT_REVERSAL_PER_LANE,
			ENC_TX_EYE_PAT_GEN,
			ENC_RX_EYE_PAT_GEN: begin
				while ((link_vif.cb1.o_valid !== 1'b1) &&
						(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == enc) &&
						!ltsm_vif.reset) begin
					skipped++;
					if (skipped == link_seq_item::pNUM_CYCLES) begin
						dummy_count++;
						skipped = 0;
					end
					@link_vif.cb1;
				end
				if (skipped > 0) shifted = 1'b1;
			end

			default: begin
				if (shifted) begin
					@(posedge ltsm_vif.i_clk_l); // Active region of new posedge i_clk_l
					@link_vif.cb1;               // Observed region of new posedge i_clk_l (0 ps)
					@link_vif.cb1;               // 1st i_dclk edge of re-aligned window (cyc = 63)
					dummy_count++;               // accounts for the 1 combined alignment cycle
					shifted = 1'b0;
					enc = ltsm_encodings_e'(ltsm_vif.i_tx_encoding);
				end
				repeat (dummy_count) send_dummy();
				dummy_count = 0;
				// If the cycle after snap-back is already another pattern state, absorb its latency too
				if (enc inside {ENC_MBINIT_REPAIRCLK_PAT_GEN, ENC_MBINIT_REPAIRVAL_PAT_GEN,
								ENC_MBINIT_REVERSAL_PER_LANE, ENC_TX_EYE_PAT_GEN, ENC_RX_EYE_PAT_GEN})
					absorb_latency(enc);
			end
		endcase
	endtask

endclass
