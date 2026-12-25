//----------------------------------------------------------------------
// ING_11: Unsupported-opcode packet handling (RTL-behavior).
// - Sends the 3 unsupported Completion opcodes (Table 7-1):
//   5'b10000 (no data), 5'b10001 (32b data), and 5'b11001 (64b data).
// - For each with-data opcode, tests both safe random data (low 5 bits
//   not 10010/11011) + 1 normal msg, and trap data (data[4:0] = 5'b11011)
//   + 2 normal msgs (1st swallowed as data, 2nd delivers intact).
// - Uses legal srcid/dstid, valid CP/DP, 32-UI gaps, and a 50-cycle
//   i_clk drain. Bit-level predictor matches RTL pairing FSM behavior.
//----------------------------------------------------------------------

class ing_11_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_11_vseq)

    function new(string name = "ing_11_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        bit[4: 0] unsupported[3] = '{5'b10000, 5'b10001, 5'b11001};
        phylink_seq_item itm;
        super.body();

        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
        end

        if(nodata_idx.size() != 104)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")
        
        // Completion without data.
        itm = phylink_seq_item::type_id::create("itm");
        itm.opcode = unsupported[0];
        itm.msgcode = 8'($urandom());
        itm.subcode = 8'($urandom());
        itm.info = 16'($urandom());
        itm.data = 'b0;
        itm.gap_msg = 32;
        itm.calc_parity();
        send(itm);

        // Header-only message.
        itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
        itm.gap_hd = 32;
        itm.gap_msg = 32;
        send(itm); 

        for(int i = 1; i<3; i++) begin
            itm = phylink_seq_item::type_id::create("itm");
            itm.opcode = unsupported[i];
            itm.has_data = 1'b1;
            do begin
                itm.data = {$urandom(), $urandom()};
            end while (itm.data[4: 0] inside {5'b10010, 5'b11011});
            itm.msgcode = 8'($urandom());
            itm.subcode = 8'($urandom());
            itm.info = 16'($urandom());
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            itm.calc_parity();
            send(itm);

            // Header-only message.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm); 

            itm = phylink_seq_item::type_id::create("itm");
            itm.opcode = unsupported[i];
            itm.has_data = 1'b1;
            itm.data = {$urandom(), $urandom()};
            itm.msgcode = 8'($urandom());
            itm.subcode = 8'($urandom());
            itm.info = 16'($urandom());
            itm.data[4: 0] = 5'b11011;
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            itm.calc_parity();
            send(itm);

            // Header-only message.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm); 

            // Header-only message.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm); 
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass