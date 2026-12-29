//----------------------------------------------------------------------
// IE_03: Back-pressure across directions (Case a + Case b).
// - Case (a) — Outgoing FIFOs FULL || Normal Incoming:
//     * Fresh bring-up with DONE_ALWAYS_ACK.
//     * tx_agt sends 40 with-data + rx_agt sends 25 with-data at
//       MINIMUM_GAP (fills u_tx_ser_fifo[32], u_tx_traffic_fifo[32],
//       u_rx_traffic_fifo[16]) || phylink_agt sends 20 incoming msgs
//       (10 TX-bound + 10 RX-bound). Drains 2000 i_clk cycles.
// - Case (b) — Incoming FIFOs FULL/Overflow || Normal Outgoing:
//     * Fresh bring-up, then test_ie sets DONE_WITHHOLD on tx/rx_agt.
//     * phylink_agt sends 32+8 TX-bound & 16+8 RX-bound (interleaved)
//       || tx_agt sends 20 & rx_agt sends 20 (NOMINAL).
//     * test_ie restores DONE_ALWAYS_ACK and drains via ie_drain_vseq.
// - Checked by egr_sbd and ing_sbd.
//----------------------------------------------------------------------
class ie_03_case_a_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_03_case_a_vseq)

    function new(string name = "ie_03_case_a_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq bringup;
        int tx_data_idx[$], rx_data_idx[$];
        super.body();

        bringup = sb_bringup_vseq::type_id::create("bringup");
        bringup.start(p_sequencer);

        foreach (CAT_KEY[i]) begin
            if (CAT_KEY[i][4:0] == 5'b11011) begin
                if (CAT_DEST_TX[i] == 1'b0) tx_data_idx.push_back(i);
                else                        rx_data_idx.push_back(i);
            end
        end

        fork
            begin
                repeat (40)
                    send_out(tx_data_idx[$urandom_range(0, tx_data_idx.size() - 1)],
                             TX, MINIMUM_GAP, 0);
            end
            begin
                repeat (25)
                    send_out(rx_data_idx[$urandom_range(0, rx_data_idx.size() - 1)],
                             RX, MINIMUM_GAP, 0);
            end
            begin
                drive_phy_burst(20);
            end
        join

        if (ie_cov != null) ie_cov.sample_ie03(0);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 5000, 2000);
    endtask
endclass

class ie_03_case_b_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_03_case_b_vseq)

    function new(string name = "ie_03_case_b_vseq");
        super.new(name);
    endfunction

    task body();
        int to_tx[$], to_rx[$], plan[$];
        super.body();

        foreach (CAT_KEY[i]) begin
            if (CAT_DEST_TX[i] == 1'b1) to_tx.push_back(i);
            else                        to_rx.push_back(i);
        end
        repeat (32 + 8) plan.push_back(to_tx[$urandom_range(0, to_tx.size() - 1)]);
        repeat (16 + 8) plan.push_back(to_rx[$urandom_range(0, to_rx.size() - 1)]);
        plan.shuffle();

        fork
            begin
                foreach (plan[k])
                    send_in(plan[k], 32, 32, phase_ps, ppm);
            end
            begin
                drive_tx_burst(20);
            end
            begin
                drive_rx_burst(20);
            end
        join

        if (ie_cov != null) ie_cov.sample_ie03(1);
    endtask
endclass

class ie_drain_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_drain_vseq)
    int unsigned cycles = 1200;

    function new(string name = "ie_drain_vseq");
        super.new(name);
    endfunction

    task body();
        super.body();
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, cycles + 500, cycles);
    endtask
endclass