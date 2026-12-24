//----------------------------------------------------------------------
// ING_02: Message with Data reception.
// - Sends all 8 implemented messages with data (opcode 5'b11011).
// - Per message, drives defined MsgInfo and data bits with: all-0,
//   all-1 (via CAT_INFO_MASK / CAT_DATA_MASK), walking-1 across each
//   defined info bit and each defined data bit, plus 10 random values.
// - Reserved bits = 0, srcid = 3'b010, dstid = 3'b110, valid CP and DP,
//   and 32-UI gaps (gap_hd = 32, gap_msg = 32).
// - Ends with a 50-cycle i_clk drain so the last message delivers.
// - Scoreboard checks exact match on destination, decoding, REQ/RESP,
//   info, data[63:0] (LSB-first, unswapped), and valid = 1.
//----------------------------------------------------------------------

class ing_02_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_02_vseq)

    function new (string name = "ing_02_vseq");
        super.new(name);
    endfunction

    task body();
        int indices[$]; // Indices of the data messages.
        int idx;
        bit[15: 0] info;
        bit[63: 0] data;
        phylink_seq_item itm;

        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b11011) begin
                indices.push_back(i); // Pushing back the header message index.
            end
        end

        if(indices.size() != CAT_N_DATA) begin
            `uvm_fatal(get_full_name(), "The count of DATA messages doesn't equal CAT_N_DATA")
        end

        foreach(indices[i]) begin
            idx = indices[i];
            // All 0s.
            send_val(idx, 0, 0);

            // All 1s.
            send_val(idx, CAT_INFO_MASK[idx], CAT_DATA_MASK[idx]);
            

            // Walking-1 on defined info bits.
            info = 'b0;
            data = 'b0;
            for(int b = 0; b < 16; b++) begin
                if(CAT_INFO_MASK[idx][b] == 1) begin
                    info = (16'h1 << b);
                    data = 0;
                    send_val(idx, info, data);
                end
            end

            // Walking-1 on defined data bits.
            info = 'b0;
            data = 'b0;
            for(int b = 0; b < 64; b++) begin
                if(CAT_DATA_MASK[idx][b] == 1) begin
                    info = 0;
                    data = 64'h1 << b;
                    send_val(idx, info, data);
                end
            end

            // 10 random values.
            repeat(10) begin
                itm = make_msg(idx);
                itm.gap_hd = 32;
                itm.gap_msg = 32;
                send(itm);
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);

    endtask

    task send_val(int idx, bit[15: 0] info, bit[63: 0] data);
        phylink_seq_item itm;
        itm = make_msg(idx);
        itm.info = info;
        itm.data = data;
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        itm.calc_parity();
        send(itm);
    endtask
endclass