//----------------------------------------------------------------------
// DF_1: Training-to-message mode switch (`o_sb_ready` handoff).
// - Completes SBINIT bring-up (`sb_bringup_vseq`), then immediately
//   sends one outgoing `SBINIT.Out_of_Reset` (`CAT_ENC[9]`) via `tx_agt`
//   and one incoming `SBINIT.Out_of_Reset` (`CAT_KEY[9]`) via `phylink_agt`.
// - Verifies clean switch from raw pattern mode to normal message mode
//   in both directions (`egr_sbd` and `ing_sbd`).
//----------------------------------------------------------------------

class df1_mode_switch_vseq extends sb_base_vseq;
    `uvm_object_utils(df1_mode_switch_vseq)

    function new(string name = "df1_mode_switch_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq  bringup = sb_bringup_vseq::type_id::create("bringup");
        tx_rx_item       tx_itm  = tx_rx_item::type_id::create("tx_itm");
        phylink_seq_item rx_itm  = phylink_seq_item::type_id::create("rx_itm");
        super.body();

        bringup.start(p_sequencer);

        if (!tx_itm.randomize() with { enc  == CAT_ENC[9];
                                       req  == CAT_IS_REQ[9];
                                       rsp  == !CAT_IS_REQ[9];
                                       info == 16'h0; })
            `uvm_fatal(get_full_name(), "Randomize failed for tx_itm")
        tx_itm.side = TX;
        start_item(tx_itm, -1, tx_sqr);
        finish_item(tx_itm);

        if (!rx_itm.randomize() with { {msgcode, subcode, opcode} == CAT_KEY[9];
                                       (info & ~CAT_INFO_MASK[9]) == 0;
                                       (data & ~CAT_DATA_MASK[9]) == 0; })
            `uvm_fatal(get_full_name(), "Randomize failed for rx_itm")
        rx_itm.gap_hd  = 32;
        rx_itm.gap_msg = 32;
        start_item(rx_itm, -1, phylink_sqr);
        finish_item(rx_itm);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass
