//----------------------------------------------------------------------
// ING_01: Header-only message reception.
// - Sends all 104 implemented header-only messages (opcode 5'b10010)
//   once in random order with defined MsgInfo, reserved bits = 0,
//   srcid = 3'b010, dstid = 3'b110, valid CP (DP = 0), and 32-UI gap.
// - Also sends directed MsgInfo = 16'hFFFF stall variants for
//   LinkMgmt.RDI.Rsp.Active (0x02/0x01) and MBTRAIN.LINKSPEED done
//   resp (0xBA/0x19) -> 106 messages total.
// - Ends with a 50-cycle i_clk drain so the last message delivers.
// - Scoreboard checks exact match on destination, decoding, REQ/RESP,
//   info, data = 0, and valid = 1.
//----------------------------------------------------------------------

class ing_01_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_01_vseq)

    function new (string name = "ing_01_vseq");
        super.new(name);
    endfunction

    task body();
        int indices[$]; // Indices of the header messages.
        int RDI_RSP_ACTIVE_idx = -1; // The info can be stall or 0's, we save its index cause send zeros info.
        int MBTRAIN_LINKSPEED_idx = -1; // The info can be stall or 0's, we save its index cause send zeros info.
        phylink_seq_item itm;
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) begin
                indices.push_back(i); // Pushing back the header message index.
            end
            if(CAT_KEY[i] == 21'h004032) RDI_RSP_ACTIVE_idx = i;
            if(CAT_KEY[i] == 21'h174332) MBTRAIN_LINKSPEED_idx = i;
        end

        if(indices.size() != CAT_N_NODATA) begin
            `uvm_fatal(get_full_name(), "Header-only messages count does not match!")
        end
        if(RDI_RSP_ACTIVE_idx == -1 || MBTRAIN_LINKSPEED_idx == -1) begin
            `uvm_fatal(get_full_name(), "RDI_RSP_ACTIVE OR MBTRAIN_LINKSPEED not detected in catalogue")
        end
        indices.shuffle();

        foreach (indices[i]) begin
            itm = make_msg(indices[i]);
            itm.gap_msg = 32; // 32-UI minimum gap.
            send(itm);
        end
        
        // Stall for RDI_RSP_ACTIVE
        itm = make_msg(RDI_RSP_ACTIVE_idx);
        itm.info = 16'hFFFF;
        itm.calc_parity();
        itm.gap_msg = 32;
        send(itm);

        // Stall for MBTRAIN_LINKSPEED_idx
        itm = make_msg(MBTRAIN_LINKSPEED_idx);
        itm.info = 16'hFFFF;
        itm.calc_parity();
        itm.gap_msg = 32;
        send(itm);

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask

endclass