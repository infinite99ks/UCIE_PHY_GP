//----------------------------------------------------------------------
// ING_21: Handshake message corruption.
// - Tests the 5 SBINIT and TRAINERROR messages: SBINIT out of Reset,
//   SBINIT done req/resp, and TRAINERROR Entry req/resp.
// - Sends 3 corrupted copies of each: random CP-covered header bit
//   flipped (5..62 via hdr_flip), bad dstid (!= 3'b110), and opcode
//   swapped to 5'b11011 with an all-zero data packet.
// - Each corrupted copy is followed by a clean copy of the same message
//   (32-UI gaps), ending with a 50-cycle i_clk drain.
// - Scoreboard checks no corrupted copy delivers with valid = 1 and
//   every intact copy arrives with valid = 1.
//----------------------------------------------------------------------

class ing_21_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_21_vseq)

    function new(string name = "ing_21_vseq");
        super.new(name);
    endfunction

    task body();
        int target_indices[5] = '{default: -1};
        // 0: SBINIT out of Reset.
        // 1: SBINIT done req.
        // 2: SBINIT done resp.
        // 3: TRAINERROR Entry req.
        // 4: TRAINERROR Entry resp.
        phylink_seq_item itm;
        super.body();

        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i] == 21'h122012) target_indices[0] = i;
            if(CAT_KEY[i] == 21'h12A032) target_indices[1] = i;
            if(CAT_KEY[i] == 21'h134032) target_indices[2] = i;
            if(CAT_KEY[i] == 21'h1CA012) target_indices[3] = i;
            if(CAT_KEY[i] == 21'h1D4012) target_indices[4] = i;
        end

        if (-1 inside {target_indices})
            `uvm_fatal(get_full_name(), "CAN'T RESOLVE INDICES")

        foreach(target_indices[i]) begin
            // Bad CP-covered bit.
            itm = make_msg(target_indices[i]);
            itm.hdr_flip = 64'h1 << $urandom_range(5, 62);
            itm.gap_msg = 32;
            send(itm);
            
            // Clean message.
            itm = make_msg(target_indices[i]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Bad dstid.
            itm = make_msg(target_indices[i]);
            itm.dstid = $urandom_range(0, 5);
            itm.calc_parity();
            itm.gap_msg = 32;
            send(itm);

            // Clean message.
            itm = make_msg(target_indices[i]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Swapped opcode.
            itm = make_msg(target_indices[i]);
            itm.opcode = 5'b11011;
            itm.has_data = 1'b1;
            itm.data = 'b0;
            itm.calc_parity();
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);
            
            // Clean message.
            itm = make_msg(target_indices[i]);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50); 
    endtask

endclass