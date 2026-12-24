//----------------------------------------------------------------------
// ING_19: Unimplemented message dropped.
// - For all 16 msgcode low nibbles (0x0..0xF) and both opcodes
//   (5'b10010, 5'b11011), sends 10 random (msgcode, subcode) pairs
//   not in CAT_KEY or CAT_UNIMPL_KEY (320 messages total).
// - Uses legal srcid/dstid, valid CP/DP, 32-UI gaps, and follows each
//   with a clean recovery message (50-cycle i_clk drain at the end).
// - Scoreboard checks every unimplemented message is silently dropped
//   and every recovery message delivers intact with valid = 1.
//----------------------------------------------------------------------

class ing_19_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_19_vseq)

    function new(string name = "ing_19_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        bit[7: 0] msgcode;
        bit[7: 0] subcode;
        phylink_seq_item itm;
        bit[4: 0] k[2] = '{5'b10010, 5'b11011};
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
        end

        if(nodata_idx.size() != CAT_N_NODATA)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        for(int nib = 0; nib < 16; nib++) begin
            foreach(k[i]) begin
                repeat(10) begin
                    do begin
                        msgcode = 8'({$urandom_range(0, 15), nib[3: 0]});
                        subcode = 8'($urandom_range(0, 255));
                    end while({msgcode, subcode, k[i]} inside {CAT_KEY} || {msgcode,subcode,k[i]} inside {CAT_UNIMPL_KEY});
                    itm = phylink_seq_item::type_id::create("itm");
                    itm.kind = packet;
                    itm.opcode = k[i];
                    itm.msgcode = msgcode;
                    itm.subcode = subcode;
                    itm.info = $urandom();
                    itm.srcid = 3'b010;
                    itm.dstid = 3'b110;
                    itm.has_data = (k[i] == 5'b11011);
                    itm.data = itm.has_data ? {$urandom(), $urandom()} : 'b0;
                    itm.gap_hd = 32;
                    itm.gap_msg = 32;
                    itm.calc_parity();
                    send(itm);

                    // Normal message recovery.
                    itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
                    itm.gap_hd = 32;
                    itm.gap_msg = 32;
                    send(itm);
                end
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask

endclass