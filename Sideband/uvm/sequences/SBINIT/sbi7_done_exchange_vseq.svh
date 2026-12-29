//----------------------------------------------------------------------
// SBI_7: `SBINIT.Done` bidirectional request/response exchange.
// - Runs `sbi6_out_of_reset_vseq` (normal mode), then exchanges
//   `SBINIT.Done` req/resp (`21'h12A032` / `21'h134032`) in both
//   directions: local TX req -> partner resp, wait 10 cycles, then
//   partner req -> local RX resp.
// - Checked by `egr_sbd` and `ing_sbd`.
//----------------------------------------------------------------------

class sbi7_done_exchange_vseq extends sb_base_vseq;
    `uvm_object_utils(sbi7_done_exchange_vseq)

    function new(string name = "sbi7_done_exchange_vseq");
        super.new(name);
    endfunction

    task send_out(int unsigned idx, side_e s);
        tx_rx_item itm = tx_rx_item::type_id::create("tx_itm");
        if (!itm.randomize() with { enc == CAT_ENC[local::idx];
                                    req == CAT_IS_REQ[local::idx];
                                    rsp == !CAT_IS_REQ[local::idx];
                                    simultaneous == 1'b0;
                                    handshake == NOMINAL;
                                    info == 16'h0; })
            `uvm_fatal(get_full_name(), "Randomize failed for tx_rx_item")
        itm.side = s;
        start_item(itm, -1, (s == TX) ? tx_sqr : rx_sqr);
        finish_item(itm);
    endtask

    task send_in(int unsigned idx);
        phylink_seq_item itm = phylink_seq_item::type_id::create("rx_itm");
        if (!itm.randomize() with { {msgcode, subcode, opcode} == CAT_KEY[local::idx];
                                    (info & ~CAT_INFO_MASK[local::idx]) == 0;
                                    (data & ~CAT_DATA_MASK[local::idx]) == 0; })
            `uvm_fatal(get_full_name(), "Randomize failed for phylink_seq_item")
        itm.gap_hd  = 32;
        itm.gap_msg = 32;
        start_item(itm, -1, phylink_sqr);
        finish_item(itm);
    endtask

    task body();
        sbi6_out_of_reset_vseq sbi6 = sbi6_out_of_reset_vseq::type_id::create("sbi6");
        int done_req_idx  = -1;
        int done_resp_idx = -1;
        super.body();

        foreach (CAT_KEY[i]) begin
            if (CAT_KEY[i] == 21'h12A032) done_req_idx  = i;
            if (CAT_KEY[i] == 21'h134032) done_resp_idx = i;
        end
        if (done_req_idx == -1 || done_resp_idx == -1)
            `uvm_fatal(get_full_name(), "Could not find SBINIT done req/resp in CAT_KEY")

        // 1. Complete training + Out of Reset exchange (normal mode)
        sbi6.timeout_mode = 1'b0;
        sbi6.start(p_sequencer);

        // 2. Local TX sends Done req -> Partner replies Done resp
        send_out(done_req_idx, TX);
        send_in(done_resp_idx);

        // Stay in SBINIT briefly (only 1/2 Done responses complete)
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 10);

        // 3. Partner sends Done req -> Local RX replies Done resp -> ready for MBINIT
        send_in(done_req_idx);
        send_out(done_resp_idx, RX);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass