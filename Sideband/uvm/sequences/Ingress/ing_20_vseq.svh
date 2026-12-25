//----------------------------------------------------------------------
// ING_20: Spec-defined unimplemented message dropped.
// - Sends all 83 entries in CAT_UNIMPL_KEY (2 EQ Preset rows are ALIAS
//   on B5/1F and BA/1F and excluded by gen_catalogue.py).
// - Uses each entry's spec opcode, legal srcid/dstid, random data if
//   opcode == 5'b11011, valid CP/DP, and 32-UI gaps.
// - Follows each with a clean recovery message (50-cycle i_clk drain).
// - Scoreboard checks every unimplemented message is silently dropped
//   and every recovery message delivers intact with valid = 1.
//----------------------------------------------------------------------

class ing_20_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_20_vseq)

    function new(string name = "ing_20_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        phylink_seq_item itm;
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
        end

        if(nodata_idx.size() != CAT_N_NODATA)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        foreach(CAT_UNIMPL_KEY[i]) begin
            // Sending unimplemented messages.
            itm = phylink_seq_item::type_id::create("itm");
            itm.msgcode = CAT_UNIMPL_KEY[i][20:13];
            itm.subcode = CAT_UNIMPL_KEY[i][12:5];
            itm.opcode  = CAT_UNIMPL_KEY[i][4:0];
            itm.kind = packet;
            itm.srcid = 3'b010;
            itm.dstid = 3'b110;
            itm.has_data = (itm.opcode == 5'b11011);
            itm.info = $urandom();
            itm.data = itm.has_data ? {$urandom(), $urandom()} : 64'h0;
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

    endtask
endclass