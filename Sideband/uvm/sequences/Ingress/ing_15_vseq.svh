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

class ing_15_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_15_vseq)
    
    function new(string name = "ing_15_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        phylink_seq_item itm;

        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
            if(CAT_KEY[i][4: 0] == 5'b11011) data_idx.push_back(i);
        end

        if(nodata_idx.size() != 104)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        if(data_idx.size() != 8)
            `uvm_fatal(get_full_name(), "Incorrect number of DATA messages")

        for(int b = 0; b < 64; b++) begin
            // Corrupted data.
            itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
            itm.data_flip = 64'h1 << b;
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Normal message recovery.
            itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);
        end
        // Corrupted header (NO_DATA)
        itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
        itm.hdr_flip = 64'h1 << 63;
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm);

        // Normal message recovery.
        itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm);

        // Corrupted header (DATA)
        itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
        itm.hdr_flip = 64'h1 << 63;
        itm.data_flip = 0;
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm);

        // Normal message recovery.
        itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm);
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass