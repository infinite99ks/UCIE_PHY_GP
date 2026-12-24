//----------------------------------------------------------------------
// ING_09: Missing-data-packet handling (RTL-behavior).
// - For each of the 8 data messages (opcode 5'b11011), sends its
//   64-bit header alone via send_raw (no data packet, real DP kept),
//   followed by a header-only message (32-UI gap) and a normal data
//   message (gap_hd = gap_msg = 32).
// - Ends with a 50-cycle i_clk drain. Bit-level predictor matches the
//   DUT pairing FSM swallowing the header-only message as data, and
//   verifies the trailing normal data message delivers with valid = 1.
//----------------------------------------------------------------------

class ing_09_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_09_vseq)

    function new(string name = "ing_09_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        bit hdr_bits[];
        bit hdr_q[$];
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
        
        foreach(data_idx[i]) begin
            hdr_q.delete();
            itm = make_msg(data_idx[i]);
            itm.hdr_pack(hdr_bits);
            foreach(hdr_bits[j]) begin
                hdr_q.push_back(hdr_bits[j]);
            end
            send_raw(hdr_q, 32);

            // Header-only message.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm); 

            // Normal data message.
            itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);            
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass