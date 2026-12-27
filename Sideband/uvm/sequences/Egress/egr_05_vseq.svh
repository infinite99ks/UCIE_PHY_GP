//----------------------------------------------------------------------
// ING_05: Idle-line quiet.
// - Holds i_rx_sb_clk and i_rx_sb_data low for 2000 UI, then sends one
//   random header-only message (32-UI gap).
// - Repeats once: holds low for 2000 UI, then sends one random message
//   with data (gap_hd = 32, gap_msg = 32).
// - Ends with a 50-cycle i_clk drain so the last message delivers.
// - Scoreboard/SVAs verify nothing is delivered during either idle window
//   and both post-idle messages arrive intact with valid = 1.
//----------------------------------------------------------------------

class ing_05_vseq extends ing_base_vseq;
 `uvm_object_utils(ing_05_vseq)

 function new(string name = "ing_05_vseq");
    super.new(name);
 endfunction

 task body();
    int nodata_idx[$];
    int data_idx[$];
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

    // Header-only after idle.
    send_idle(2000);
    itm = make_msg(nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]);
    itm.gap_msg = 32;
    send(itm);

    // Data after idle.
    send_idle(2000);
    itm = make_msg(data_idx[$urandom_range(0, data_idx.size() - 1)]);
    itm.gap_hd =32;
    itm.gap_msg = 32;
    send(itm);
    send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);

 endtask


endclass