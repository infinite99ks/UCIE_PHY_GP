class ie_base_vseq extends ing_base_vseq;
    `uvm_object_utils(ie_base_vseq)

    int unsigned phase_ps = 0;
    int ppm = 0;
    int unsigned out_min_delay = 0;
    int unsigned out_max_delay = 10;
    ie_cover ie_cov;

    function new(string name = "ie_base_vseq");
        super.new(name);
    endfunction

    task body();
        super.body();
        void'(uvm_config_db#(ie_cover)::get(null, "", "ie_cov", ie_cov));
    endtask

    function int find_key(logic [20:0] key);
        foreach (CAT_KEY[i])
            if (CAT_KEY[i] == key) return i;
        `uvm_fatal(get_full_name(), $sformatf("Key 21'h%0h not found in CAT_KEY", key))
        return -1;
    endfunction

    task send_out(int idx, side_e s,
                  handshake_style_e hs = NOMINAL,
                  int unsigned delay = 0);
        tx_rx_item itm = tx_rx_item::type_id::create("out_itm");
        if (!itm.randomize() with { enc == CAT_ENC[local::idx];
                                    req == CAT_IS_REQ[local::idx];
                                    rsp == !CAT_IS_REQ[local::idx];
                                    simultaneous == 1'b0;
                                    handshake == local::hs;
                                    delay == local::delay;
                                    (info & ~CAT_INFO_MASK[local::idx]) == 0;
                                    (data & ~CAT_DATA_MASK[local::idx]) == 0; })
            `uvm_fatal(get_full_name(), "Randomize failed for out_itm")
        itm.side = s;
        start_item(itm, -1, (s == TX) ? tx_sqr : rx_sqr);
        finish_item(itm);
    endtask

    task send_in(int idx,
                 int unsigned gap_hd = 32,
                 int unsigned gap_msg = 32,
                 int unsigned phase_ps = 0,
                 int ppm = 0);
        phylink_seq_item itm = make_msg(idx);
        itm.gap_hd = gap_hd;
        itm.gap_msg = gap_msg;
        itm.phase_ps = phase_ps;
        itm.ppm = ppm;
        send(itm);
    endtask

    virtual task drive_tx_burst(int unsigned n);
        int nodata[$], withdata[$], idx;
        foreach (CAT_KEY[i]) begin
            if (CAT_DEST_TX[i] == 1'b0) begin
                if (CAT_KEY[i][4:0] == 5'b11011) 
                    withdata.push_back(i);
                else 
                    nodata.push_back(i);
            end
        end
        repeat (n) begin
            if (withdata.size() > 0 && $urandom_range(0, 1))
                idx = withdata[$urandom_range(0, withdata.size() - 1)];
            else
                idx = nodata[$urandom_range(0, nodata.size() - 1)];
            send_out(idx, TX, NOMINAL, $urandom_range(out_min_delay, out_max_delay));
        end
    endtask

    virtual task drive_rx_burst(int unsigned n);
        int nodata[$], withdata[$], idx;
        foreach (CAT_KEY[i]) begin
            if (CAT_DEST_TX[i] == 1'b1) begin
                if (CAT_KEY[i][4:0] == 5'b11011) 
                    withdata.push_back(i);
                else 
                    nodata.push_back(i);
            end
        end
        repeat (n) begin
            if (withdata.size() > 0 && $urandom_range(0, 1))
                idx = withdata[$urandom_range(0, withdata.size() - 1)];
            else
                idx = nodata[$urandom_range(0, nodata.size() - 1)];
            send_out(idx, RX, NOMINAL, $urandom_range(out_min_delay, out_max_delay));
        end
    endtask

    virtual task drive_phy_burst(int unsigned n);
        int tx_nodata[$], tx_data[$], rx_nodata[$], rx_data[$], plan[$];
        foreach (CAT_KEY[i]) begin
            if (CAT_DEST_TX[i] == 1'b1) begin
                if (CAT_KEY[i][4:0] == 5'b11011) 
                    tx_data.push_back(i);
                else 
                    tx_nodata.push_back(i);
            end else begin
                if (CAT_KEY[i][4:0] == 5'b11011) 
                    rx_data.push_back(i);
                else 
                    rx_nodata.push_back(i);
            end
        end
        repeat (n / 2) begin
            if (tx_data.size() > 0 && $urandom_range(0, 1))
                plan.push_back(tx_data[$urandom_range(0, tx_data.size() - 1)]);
            else
                plan.push_back(tx_nodata[$urandom_range(0, tx_nodata.size() - 1)]);
        end
        repeat (n - (n / 2)) begin
            if (rx_data.size() > 0 && $urandom_range(0, 1))
                plan.push_back(rx_data[$urandom_range(0, rx_data.size() - 1)]);
            else
                plan.push_back(rx_nodata[$urandom_range(0, rx_nodata.size() - 1)]);
        end
        plan.shuffle();
        foreach (plan[k])
            send_in(plan[k], 32, 32, phase_ps, ppm);
    endtask

    virtual task run_full_duplex(int unsigned ltsm_delay_ns, int unsigned phy_delay_ns,
                                 int unsigned n_tx = 20, int unsigned n_rx = 20, int unsigned n_phy = 40);
        fork
            begin #(ltsm_delay_ns * 1ns); drive_tx_burst(n_tx); end
            begin #(ltsm_delay_ns * 1ns); drive_rx_burst(n_rx); end
            begin #(phy_delay_ns  * 1ns); drive_phy_burst(n_phy); end
        join
    endtask
endclass
