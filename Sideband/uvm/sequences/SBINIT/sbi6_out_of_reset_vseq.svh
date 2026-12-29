//----------------------------------------------------------------------
// SBI_6: `SBINIT.Out_of_Reset` handshake (normal and timeout modes).
// - Normal  (`timeout_mode = 0`): after bring-up, `tx_agt` repeats
//   `SBINIT.Out_of_Reset` 3x, partner replies via `phylink_agt` -> stops.
// - Timeout (`timeout_mode = 1`): `tx_agt` repeats `SBINIT.Out_of_Reset`
//   3x with partner silent, then `PULSE_TIMER` triggers timeout exit.
// - Checked by `egr_sbd` and `ing_sbd`.
//----------------------------------------------------------------------

// - Normal  (timeout_mode = 0): TX repeats Out of Reset 3x, partner replies -> TX stops.
// - Timeout (timeout_mode = 1): TX repeats Out of Reset 3x, partner stays silent -> PULSE_TIMER -> TX stops.
class sbi6_out_of_reset_vseq extends sb_base_vseq;
    `uvm_object_utils(sbi6_out_of_reset_vseq)

    bit timeout_mode = 1'b0;

    function new(string name = "sbi6_out_of_reset_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq  bringup = sb_bringup_vseq::type_id::create("bringup");
        tx_rx_item       tx_itm;
        phylink_seq_item rx_itm;
        super.body();

        bringup.start(p_sequencer);

        repeat (3) begin
            tx_itm = tx_rx_item::type_id::create("tx_itm");
            if (!tx_itm.randomize() with { enc == CAT_ENC[9]; req == CAT_IS_REQ[9]; rsp == !CAT_IS_REQ[9];
                                           simultaneous == 1'b0; handshake == NOMINAL; info == 16'h0; })
                `uvm_fatal(get_full_name(), "Randomize failed for tx_itm")
            tx_itm.side = TX;
            start_item(tx_itm, -1, tx_sqr);
            finish_item(tx_itm);
        end

        if (!timeout_mode) begin
            rx_itm = phylink_seq_item::type_id::create("rx_itm");
            if (!rx_itm.randomize() with { {msgcode, subcode, opcode} == CAT_KEY[9];
                                           (info & ~CAT_INFO_MASK[9]) == 0;
                                           (data & ~CAT_DATA_MASK[9]) == 0; })
                `uvm_fatal(get_full_name(), "Randomize failed for rx_itm")
            rx_itm.gap_hd  = 32;
            rx_itm.gap_msg = 32;
            start_item(rx_itm, -1, phylink_sqr);
            finish_item(rx_itm);
        end else begin
            send_ltsm(ltsm_seq_item::PULSE_TIMER);
        end

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass