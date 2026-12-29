//----------------------------------------------------------------------
// IE_04: Reset in the middle of traffic (5 reset points + recovery).
// - Repeats across 5 mid-traffic reset points (reset_point = 0..4):
//     0: mid outgoing header        (155 ns)
//     1: mid outgoing data          (275 ns, 1st TX msg forced with-data)
//     2: mid incoming header        ( 40 ns)
//     3: mid incoming data          (160 ns, 1st RX msg forced with-data)
//     4: pin gap with queues active (460 ns)
// - Asserts i_reset mid-traffic, holds 30 cycles so in-flight BFM calls
//   finish cleanly under reset, waits 30 cycles post-reset to verify
//   zero stale/phantom messages, re-runs sb_bringup_vseq, then drives
// - Both egr_sbd and ing_sbd auto-flush on i_reset.
//----------------------------------------------------------------------
class ie_04_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_04_vseq)

    function new(string name = "ie_04_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq bringup;
        bit stop_traffic;
        int tx_data_i, rx_data_i;
        int tx_all[$], rx_all[$];
        int unsigned rst_delay_ns;
        super.body();

        tx_data_i = find_key(21'h14A01B); // MBINIT.PARAM req  (TX out, with data)
        rx_data_i = find_key(21'h15401B); // MBINIT.PARAM resp (TX in, with data)

        foreach (CAT_KEY[i]) begin
            if (CAT_DEST_TX[i] == 1'b0) tx_all.push_back(i);
            else                        rx_all.push_back(i);
        end

        for (int reset_point = 0; reset_point < 5; reset_point++) begin
            bringup = sb_bringup_vseq::type_id::create($sformatf("bringup_pre_%0d", reset_point));
            bringup.start(p_sequencer);

            case (reset_point)
                0: rst_delay_ns = 155; // mid outgoing header (120..200 ns)
                1: rst_delay_ns = 285; // mid outgoing data   (240..320 ns)
                2: rst_delay_ns = 40;  // mid incoming header (  0.. 80 ns)
                3: rst_delay_ns = 160; // mid incoming data   (120..200 ns)
                4: rst_delay_ns = 460; // reset mid gap while fifos aren't empty
            endcase

            stop_traffic = 1'b0;
            fork
                begin
                    if (!stop_traffic) send_out(tx_data_i, TX, NOMINAL, 0);
                    for (int k = 1; k < 20 && !stop_traffic; k++)
                        send_out(tx_all[$urandom_range(0, tx_all.size() - 1)],
                                 TX, NOMINAL, $urandom_range(0, 5));
                end
                begin
                    for (int k = 0; k < 20 && !stop_traffic; k++)
                        send_out(rx_all[$urandom_range(0, rx_all.size() - 1)],
                                 RX, NOMINAL, $urandom_range(0, 5));
                end
                begin
                    if (!stop_traffic) send_in(rx_data_i, 32, 32, phase_ps, ppm);
                    for (int k = 1; k < 40 && !stop_traffic; k++)
                        send_in($urandom_range(0, CAT_N - 1), 32, 32, phase_ps, ppm);
                end
                begin
                    #(rst_delay_ns * 1ns);
                    stop_traffic = 1'b1;
                    send_ltsm(ltsm_seq_item::RESET, 1'b0, 1000, 1, 30);
                end
            join
            if (ie_cov != null) ie_cov.sample_ie04(reset_point);

            send_ltsm(ltsm_seq_item::WAIT_CYCLES, 1'b0, 1000, 30);

            bringup = sb_bringup_vseq::type_id::create($sformatf("bringup_post_%0d", reset_point));
            bringup.start(p_sequencer);

            run_full_duplex(0, 0, 10, 10, 10);
            send_ltsm(ltsm_seq_item::WAIT_CYCLES, 1'b0, 1000, 600);
        end
    endtask
endclass