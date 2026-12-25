//----------------------------------------------------------------------
// ING_17: Opcode selects the message.
// - Tests all 112 implemented messages with their opcode swapped
//   (5'b10010 <-> 5'b11011) and an all-zero second packet appended
//   (has_data = 1, data = 0) so the next header cannot be misread.
// - Recomputes valid CP/DP (dp stays 0 since ^64'h0 == 0), uses 32-UI
//   gaps, and follows each swapped packet with an intact copy.
// - Ends with a 50-cycle i_clk drain. Scoreboard checks no swapped
//   packet delivers with valid = 1 and every clean copy passes.
//----------------------------------------------------------------------

class ing_17_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_17_vseq)

    function new(string name = "ing_17_vseq");
        super.new(name);
    endfunction

    task body();
        phylink_seq_item itm;
        super.body();

        foreach(CAT_KEY[i]) begin
            itm = make_msg(i);
            // Swapping the message opcode to the wrong one, DUT should drop it.
            if(itm.opcode == 5'b10010) itm.opcode = 5'b11011;
            else if(itm.opcode == 5'b11011) itm.opcode = 5'b10010;
            itm.has_data = 1'b1;
            itm.data = 'b0;
            // Keeps the second packet from looking like a header, ^64'b0 == 0 and dp == 0.
            itm.calc_parity();
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);

            // Sending a clean recovery copy afterwards.
            itm = make_msg(i);
            itm.gap_hd = 32;
            itm.gap_msg = 32;
            send(itm);
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50); 
    endtask
endclass