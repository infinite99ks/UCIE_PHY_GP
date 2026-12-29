//----------------------------------------------------------------------
// IE_02: Full-duplex traffic (3-branch fork...join + arbiter stress).
// - Repeats 3 times with phylink_agt starting BEFORE, TOGETHER WITH,
//   and AFTER the LTSM burst (each starting from fresh bring-up).
// - Each burst runs concurrently:
//     * tx_agt: 20 outgoing msgs (mixed hdr/data, 0..10 i_clk delay)
//     * rx_agt: 20 outgoing msgs (mixed hdr/data, 0..10 i_clk delay)
//     * phylink_agt: 40 incoming msgs (20 TX-bound + 20 RX-bound, 32-UI gap)
// - Checked by egr_sbd and ing_sbd.
//----------------------------------------------------------------------
class ie_02_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_02_vseq)

    function new(string name = "ie_02_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq bringup;
        int unsigned ltsm_dly, phy_dly;
        super.body();

        for (int align = 0; align < 3; align++) begin
            bringup = sb_bringup_vseq::type_id::create($sformatf("bringup_%0d", align));
             bringup.phase_ps = phase_ps;
            bringup.ppm = ppm;
            bringup.start(p_sequencer);

            case (align)
                0: begin ltsm_dly = 300; phy_dly = 0;   end // phylink BEFORE LTSM burst
                1: begin ltsm_dly = 0;   phy_dly = 0;   end // TOGETHER
                2: begin ltsm_dly = 0;   phy_dly = 300; end // phylink AFTER LTSM burst
            endcase

            run_full_duplex(ltsm_dly, phy_dly, 20, 20, 40);
            if (ie_cov != null) ie_cov.sample_ie02(align);

            send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 2000, 1200);
        end
    endtask
endclass