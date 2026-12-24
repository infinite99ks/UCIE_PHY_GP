//----------------------------------------------------------------------
// ING_15: Data parity check.
// - Flips each of the 64 data bits (0..63) one at a time via data_flip
//   on a random message with data (hdr_flip = 0).
// - Also flips DP (header bit 63) via hdr_flip on one random header-only
//   message and one random data message.
// - Every corrupted message is followed by a clean recovery message
//   (32-UI gaps), ending with a 50-cycle i_clk drain.
// - Scoreboard checks no corrupted packet is delivered with valid = 1
//   and every recovery message arrives intact with valid = 1.
//----------------------------------------------------------------------

class ing_16_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_16_vseq)

    function new(string name = "ing_16_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        phylink_seq_item itm;
        int target_cp[2] = '{0, 1};
        int target_dp[2] = '{0, 1};

        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010 && CAT_INFO_MASK[i][0] == 1) nodata_idx.push_back(i);
            if(CAT_KEY[i][4: 0] == 5'b11011 && CAT_INFO_MASK[i][0] == 1 && CAT_DATA_MASK[i][0] == 1) data_idx.push_back(i);
        end

        if(nodata_idx.size() == 0 || data_idx.size() == 0)
            `uvm_fatal(get_full_name(), "NO_DATA and DATA queues are empty.")

        // Header-only.        
        foreach (target_cp[i]) begin
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            if(itm.cp != target_cp[i]) begin
                itm.info[0] = ~itm.info[0];
            end
                itm.calc_parity();
                itm.gap_msg = 32;
                send(itm);
        end

        // Data.
        foreach (target_cp[i]) begin
            foreach(target_dp[j]) begin
                itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
                if(itm.cp != target_cp[i]) begin
                    itm.info[0] = ~itm.info[0];
                end
                if(itm.dp != target_dp[j]) begin
                    itm.data[0] = ~itm.data[0];
                end
                    itm.calc_parity();
                    itm.gap_hd = 32;
                    itm.gap_msg = 32;
                    send(itm);
            end
        end

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask

endclass