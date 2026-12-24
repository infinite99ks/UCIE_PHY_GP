//----------------------------------------------------------------------
// ING_14: Control parity check.
// - Sweeps all 58 non-opcode header bits covered by CP (bits 5..62,
//   including CP itself at bit 62; opcode [4:0] and DP [63] excluded).
// - For each bit position, flips that single wire bit via hdr_flip on
//   one random header-only message and one random data message (data
//   packet intact), each followed by a clean recovery message (32-UI gaps).
// - Ends with a 50-cycle i_clk drain. Scoreboard checks no corrupted
//   packet is delivered with valid = 1 and every recovery message passes.
//----------------------------------------------------------------------

class ing_14_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_14_vseq)
    
    function new(string name = "ing_14_vseq");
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

        for(int b = 5; b < 63; b++) begin
            // Corrupted header-only.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.hdr_flip = 64'h1 << b;
            itm.gap_msg = 32;
            send(itm);

            // Normal message recovery.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.hdr_flip = 0;
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Corrupted data.
            itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
            itm.hdr_flip = 64'h1 << b;
            itm.data_flip = 0;
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Normal message recovery.
            itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
            itm.hdr_flip =0;
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass