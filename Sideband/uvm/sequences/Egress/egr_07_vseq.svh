//----------------------------------------------------------------------
// ING_07: Long-burst packet handling (RTL-behavior).
// - Sends 64 + E bits (a complete header-only message plus the first
//   E bits of another, E in 1..63 covering bins {1, 2:62, 63}) via
//   send_raw with a 32-UI gap, then a normal header-only message.
// - Drains 50 i_clk cycles, resets the DUT (flushing both deserializer
//   and ing_predictor.bit_q), and sends a second normal header-only
//   message to confirm clean recovery.
// - First 64 bits deliver intact with valid = 1; extra E bits shift
//   subsequent words until reset.
//----------------------------------------------------------------------

class ing_07_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_07_vseq)

    function new(string name = "ing_07_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        phylink_seq_item itm;
        int E[10] = '{1, 2, 6, 12, 24, 33, 47, 51, 60, 63}; // Arbitrary values for first N bits.
        bit full_bits[];
        bit long_bits[$];
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) nodata_idx.push_back(i);
        end

        if(nodata_idx.size() != CAT_N_NODATA)
            `uvm_fatal(get_full_name(), "Incorrect number of NO_DATA messages")

        foreach(E[i]) begin
            // Resetting first.
            send_ltsm(ltsm_seq_item::RESET);
            send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b0);

            // Sending the first N bits.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.hdr_pack(full_bits);
            long_bits.delete(); // Deleting to avoid accumulation.
            for(int j = 0; j <64; j++) begin
                long_bits.push_back(full_bits[j]);
            end

            // Sending the first N bits.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.hdr_pack(full_bits);
            for(int j = 0; j <E[i]; j++) begin
                long_bits.push_back(full_bits[j]);
            end
            send_raw(long_bits, 32);
            
            // Normal message recovery.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50); // Drain briefly.

            send_ltsm(ltsm_seq_item::RESET);
            send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b0);

            // Normal message recovery.
            itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50); // Drain briefly.
        end
        
    endtask
endclass