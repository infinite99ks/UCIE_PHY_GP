//----------------------------------------------------------------------
// SBI_5 (Message Check): First valid message after SBINIT training.
// - Completes SBINIT bring-up (`sb_bringup_vseq`), then drives one valid
//   incoming message (`CAT_KEY[0]`, 32-UI gaps) from `phylink_agt`.
// - Verifies the DUT cleanly accepts and delivers the first message once
//   `o_sb_ready` is asserted (`ing_sbd`).
//----------------------------------------------------------------------

class sbi5_msg_vseq extends sb_base_vseq;
    `uvm_object_utils(sbi5_msg_vseq)

    function new(string name = "sbi5_msg_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq bringup = sb_bringup_vseq::type_id::create("bringup");
        phylink_seq_item itm = phylink_seq_item::type_id::create("itm");
        super.body();

        bringup.start(p_sequencer);

        if (!itm.randomize() with { {msgcode, subcode, opcode} == CAT_KEY[0];
                                    (info & ~CAT_INFO_MASK[0]) == 0;
                                    (data & ~CAT_DATA_MASK[0]) == 0; })
            `uvm_fatal(get_full_name(), "Randomize failed in sbi5_msg_vseq")

        itm.gap_hd  = 32;
        itm.gap_msg = 32;
        start_item(itm, -1, phylink_sqr);
        finish_item(itm);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass
