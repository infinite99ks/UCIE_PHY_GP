//----------------------------------------------------------------------
// ING_03: Inter-packet gap tolerance.
// - Sends 9 messages with data, alternating MBINIT.PARAM configuration
//   req (21'h14A01B, RX) and resp (21'h15401B, TX).
// - Covers every (gap_hd, gap_msg) pair from {32, 33, 200} UI once.
// - Defined MsgInfo/data only, reserved bits = 0, srcid = 3'b010,
//   dstid = 3'b110, valid CP and DP; clock and data stay low in gaps.
// - Ends with a 50-cycle i_clk drain so the last message delivers.
// - Scoreboard checks each message arrives once in order per side
//   with matching decoding, REQ/RESP, info, data, and valid = 1.
//----------------------------------------------------------------------

class ing_03_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_03_vseq)

    function new(string name = "ing_03_vseq");
        super.new(name);
    endfunction

    task body();
        int req_idx = -1;
        int rsp_idx = -1;
        int unsigned gap_hd[3], gap_msg[3];
        int count = 0;
        int idx;
        phylink_seq_item itm;

        gap_hd = '{32, 33, 200}; // Spec min, min+1, long gap.
        gap_msg = '{32, 33, 200};
        super.body();

        foreach (CAT_KEY[i]) begin
            if(CAT_KEY[i] == 21'h14A01B) req_idx = i;
            if(CAT_KEY[i] == 21'h15401B) rsp_idx = i;
        end

        if(req_idx == -1 || rsp_idx == -1)
            `uvm_fatal(get_full_name(), "CAN'T RESOLVE MBINIT.PARAM config req or rsp.") 

        foreach(gap_hd[i]) begin
            foreach(gap_msg[j]) begin
                idx = (count%2 == 0) ? req_idx : rsp_idx;
                itm = make_msg(idx);
                itm.gap_hd = gap_hd[i];
                itm.gap_msg = gap_msg[j];
                send(itm);
                count++;
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);

    endtask
endclass