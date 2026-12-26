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
		@(posedge ltsm_vif.i_clk_l); 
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

		// Absorb startup latency when entering a pattern state;
		// re-align to posedge i_clk_l and flush deferred dummies on pattern exit.
		if (cur_enc != prev_enc) begin
			int skipped = 0;
			case (cur_enc)
				ENC_MBINIT_REPAIRCLK_PAT_GEN: begin
					@link_vif.cb1;
					while ((link_vif.cb1.o_clk_p !== 1'b1) &&
							(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == cur_enc) &&
							!ltsm_vif.reset) begin
						skipped++;
						if (skipped == link_seq_item::pNUM_CYCLES) begin
							dummy_count++;
							skipped = 0;
						end
						@link_vif.cb1;
					end
					if (skipped > 0) shifted = 1'b1;
					bit0_sampled = 1'b1;
				end

				ENC_MBINIT_REPAIRVAL_PAT_GEN,
				ENC_MBINIT_REVERSAL_PER_LANE,
				ENC_TX_EYE_PAT_GEN,
				ENC_RX_EYE_PAT_GEN: begin
					@link_vif.cb1;
					while ((link_vif.cb1.o_valid !== 1'b1) &&
							(ltsm_encodings_e'(ltsm_vif.i_tx_encoding) == cur_enc) &&
							!ltsm_vif.reset) begin
						skipped++;
						if (skipped == link_seq_item::pNUM_CYCLES) begin
							dummy_count++;
							skipped = 0;
						end
						@link_vif.cb1;
					end
					if (skipped > 0) shifted = 1'b1;
					bit0_sampled = 1'b1;
				end

				default: begin
					// Non-pattern states (RESET, idle, impedance check): sample immediately
					if (shifted) begin
						@(posedge ltsm_vif.i_clk_l); // snap back to exact posedge i_clk_l
						dummy_count++;               // 1 cycle for (skipped + remaining = 64)
						shifted = 1'b0;
						cur_enc = ltsm_encodings_e'(ltsm_vif.i_tx_encoding);
					end
					repeat (dummy_count) send_dummy(); // drain excess exp_tr items in comparator
					dummy_count  = 0;
					bit0_sampled = 1'b0;
				end
			endcase

			prev_enc = cur_enc;
		end

		// Group 64 i_dclk beats into 1 link_seq_item
		for (int cyc = link_seq_item::pNUM_CYCLES - 1; cyc >= 0; cyc--) begin
			if (!(cyc == 63 && bit0_sampled))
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
endclass
