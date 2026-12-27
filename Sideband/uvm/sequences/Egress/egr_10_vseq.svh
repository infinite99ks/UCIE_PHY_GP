//----------------------------------------------------------------------
// ING_10: Data word bit-position integrity.
// - Sends Tx Init D to C results resp (21'h11407B, TX) and Start Tx Init
//   D to C eye sweep req (21'h10A0BB, RX).
// - Per message, drives 130 data patterns: all-0, all-1, walking-1
//   across all 64 bits, and walking-0 across all 64 bits.
// - Intentionally sets reserved bits [63:60] on the eye sweep req;
//   keeps defined MsgInfo, srcid = 3'b010, dstid = 3'b110, valid CP/DP,
//   and 32-UI gaps (gap_hd = 32, gap_msg = 32).
// - Ends with a 50-cycle i_clk drain. Scoreboard checks exact bit-for-bit
//   data[63:0], destination, decoding, REQ/RESP, info, and valid = 1.
//----------------------------------------------------------------------

class ing_10_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_10_vseq)

    function new(string name = "ing_10_vseq");
        super.new(name);
    endfunction

    task body();
        int test_indices[2] = '{default: -1}; // 0: Tx Init D to C results resp. 1: Start Tx Init D to C eye sweep req.
        bit[63: 0] data;
        super.body();

        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i] == 21'h11407B) test_indices[0] = i;
            if(CAT_KEY[i] == 21'h10A0BB) test_indices[1] = i;
        end

        if(test_indices[0] == -1 || test_indices[1] == -1)
            `uvm_fatal(get_full_name(), "CAN'T RESOLVE INDICES FOR ING_10 MSGs")
        
        foreach(test_indices[i]) begin
            
            // Tx Init D to C results resp.
            send_data(test_indices[i], 64'h0); // All 0's.
            send_data(test_indices[i], '1); // All 1's.

            // Walking 1's.
            for(int b = 0; b < 64; b++) begin
                data = 64'h1 << b;
                send_data(test_indices[i], data);
            end

            // Walking 0's.
            for(int b = 0; b < 64; b++) begin
                data = ~(64'h1 << b);
                send_data(test_indices[i], data);
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask

    task send_data(int idx, bit[63: 0] data);
        phylink_seq_item itm;
        itm = make_msg(idx);
        itm.data = data;
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        itm.calc_parity();
        send(itm);
    endtask
endclass