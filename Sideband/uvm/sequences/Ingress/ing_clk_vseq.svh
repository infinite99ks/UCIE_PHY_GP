//----------------------------------------------------------------------
// ing_clk_vseq: Covers ING_12 (phase offset in ps) and ING_13 (freq offset
// in ppm) CDC scenarios using 100 random mixed messages (32-UI gaps).
// - ING_12: i_rx_sb_clk phase (+PHASE_PS) & i_clk phase (-gI_CLK_PHASE_PS)
// - ING_13: i_rx_sb_clk frequency drift (+PPM=+1000 / -1000)
// - Skips sb_bringup_vseq (message mode only, i_sb_init_start = 0) so
//   phylink_bfm locks this sequence's phase_ps and ppm on its first drive.
// -Checked by ing_scoreboard and ing_cdc_sva.sv
//----------------------------------------------------------------------

class ing_clk_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_clk_vseq)

    int unsigned phase_ps = 0; // ING_12
    int ppm = 0; // ING_13

    function new(string name = "ing_clk_vseq");
        super.new(name);
    endfunction

    task body();
        int nodata_idx[$];
        int data_idx[$];
        int picked_idx;
        phylink_seq_item itm;
        super.body();

        foreach (CAT_KEY[i]) begin
            if (CAT_KEY[i][4:0] == 5'b10010) nodata_idx.push_back(i);
            if (CAT_KEY[i][4:0] == 5'b11011) data_idx.push_back(i);
        end

        send_ltsm(ltsm_seq_item::RESET);

        repeat (100) begin
            picked_idx = ($urandom_range(0, 1) == 0)
                ? nodata_idx[$urandom_range(0, nodata_idx.size() - 1)]
                : data_idx[$urandom_range(0, data_idx.size() - 1)];

            itm = make_msg(picked_idx);
            itm.gap_hd   = 32;
            itm.gap_msg  = 32;
            itm.phase_ps = phase_ps;
            itm.ppm      = ppm;
            send(itm);
        end

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass
