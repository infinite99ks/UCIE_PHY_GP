//----------------------------------------------------------------------
// ING_18: Source and destination ID filter.
// - Tests all 63 illegal (srcid, dstid) pairs (every 3-bit pair except
//   srcid = 3'b010, dstid = 3'b110).
// - Sends each pair once as a header-only message and once as a data
//   message with valid CP/DP and 32-UI gaps, each followed by an intact
//   copy of the same message using legal IDs.
// - Ends with a 50-cycle i_clk drain. Scoreboard checks every bad-ID
//   message is silently dropped and every legal-ID copy delivers fine.
//----------------------------------------------------------------------

class ing_18_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_18_vseq)

    function new(string name = "ing_18_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        int nodata_rnd;
        int data_rnd;
        phylink_seq_item itm;

        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
            if(CAT_KEY[i][4: 0] == 5'b11011) data_idx.push_back(i);
        end

        if(nodata_idx.size() != CAT_N_NODATA)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        if(data_idx.size() != CAT_N_DATA)
            `uvm_fatal(get_full_name(), "Incorrect number of DATA messages")
        
        // Checking that the DUT only accepts srcid = 010 and dstid = 110.
        // So we are trying all other combinations.
        for(int s = 0; s<8; s++) begin
            for(int d = 0; d < 8; d++) begin
                if(s == 3'b010 && d == 3'b110) continue;
                // Bad-ID header-only.
                nodata_rnd = nodata_idx[$urandom_range(0, nodata_idx.size() - 1)];
                data_rnd = data_idx[$urandom_range(0, data_idx.size() - 1)];
                itm = make_msg(nodata_rnd);
                itm.srcid = s;
                itm.dstid = d;
                itm.calc_parity();
                itm.gap_msg = 32;
                send(itm);

                // Same message, regular ID.
                itm = make_msg(nodata_rnd);
                itm.gap_hd = 32;
                itm.gap_msg = 32;
                send(itm);

                // Bad-ID data.
                itm = make_msg(data_rnd);
                itm.srcid = s;
                itm.dstid = d;
                itm.calc_parity();
                itm.gap_hd = 32;
                itm.gap_msg = 32;
                send(itm);

                // Same message, regular ID.
                itm = make_msg(data_rnd);
                itm.gap_hd = 32;
                itm.gap_msg = 32;
                send(itm);
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass