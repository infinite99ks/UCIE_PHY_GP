//----------------------------------------------------------------------
// ING_08: Short-gap handling (RTL-behavior).
// - Sends 9 messages with data covering every (gap_hd, gap_msg) bin
//   combination in {0, 1..30, 31} x {0, 1..30, 31} UI (below the 32-UI
//   spec minimum), clock and data low during every gap.
// - Ends with a 50-cycle i_clk drain. Scoreboard checks every message
//   delivers once in order per side with valid = 1 (mismatches under
//   32 UI are logged as findings per the verification plan).
//----------------------------------------------------------------------

class ing_08_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_08_vseq)
    
    function new(string name = "ing_08_vseq");
        super.new(name);
    endfunction

    task body();
        int data_idx[$];
        phylink_seq_item itm;
        int gap_msg[3] = '{0, $urandom_range(1, 30), 31};
        int gap_hd[3] = '{0, $urandom_range(1, 30), 31};
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b11011) data_idx.push_back(i);
        end

        if(data_idx.size() != CAT_N_DATA)
            `uvm_fatal(get_full_name(), "Incorrect number of DATA messages")

        foreach(gap_msg[i]) begin
            foreach(gap_hd[j]) begin
                // Normal message recovery.
                itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
                itm.gap_hd = gap_hd[i];
                itm.gap_msg = gap_msg[j];
                send(itm); 
            end
        end
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass