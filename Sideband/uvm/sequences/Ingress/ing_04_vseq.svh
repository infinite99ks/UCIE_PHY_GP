//----------------------------------------------------------------------
// ING_04: Back-to-back packet reception.
// - Sends 100 random messages (50/50 split between the 104 header-only
//   and 8 data messages) with fixed 32-UI gaps (gap_hd = gap_msg = 32).
// - Followed by 4 directed pairs (8 messages) covering every consecutive
//   transition: no-data->no-data, no-data->data, data->no-data, data->data.
// - Defined MsgInfo/data only, reserved bits = 0, srcid = 3'b010,
//   dstid = 3'b110, valid CP and DP.
// - Ends with a 50-cycle i_clk drain so the last message delivers.
// - Scoreboard checks exact match, order per side, and sent == delivered.
//----------------------------------------------------------------------

class ing_04_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_04_vseq)

    function new (string name = "ing_04_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        int picked_idx;
        int coin_flip;
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
            if(CAT_KEY[i][4: 0] == 5'b11011) data_idx.push_back(i);
        end
        
        if(nodata_idx.size() != 104)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        if(data_idx.size() != 8)
            `uvm_fatal(get_full_name(), "Incorrect number of DATA messages")

        repeat(100) begin
            coin_flip = $urandom_range(0,1);
            picked_idx = !(coin_flip) ? nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]: data_idx[$urandom_range(0, data_idx.size() -1)];
            send_32(picked_idx);
        end

        // 4 directed pairs.
        // NO_DATA -> NO_DATA.
        send_32(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
        send_32(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);

        // NO_DATA -> DATA.
        send_32(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
        send_32(data_idx[$urandom_range(0, data_idx.size() - 1)]);

        // DATA -> NO_DATA.
        send_32(data_idx[$urandom_range(0, data_idx.size() - 1)]);
        send_32(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);

        // DATA -> DATA.
        send_32(data_idx[$urandom_range(0, data_idx.size() - 1)]);
        send_32(data_idx[$urandom_range(0, data_idx.size() - 1)]);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask

    task send_32(int idx);
        phylink_seq_item itm;
        itm = make_msg(idx);
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm);
    endtask
endclass