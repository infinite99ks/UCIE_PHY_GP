//Reserved bits in this testcase are driven deliberately

class egr_03_vseq extends egr_base_vseq;
    `uvm_object_utils(egr_03_vseq)

    function new (string name = "egr_03_vseq");
        super.new(name);
    endfunction

    task body();
        int tx_nodata_idx[$];
        int tx_data_idx[$];
        int rx_nodata_idx[$];
        int rx_data_idx[$];

        super.body();
           
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010 && CAT_INFO_MASK[i][0] && !CAT_DEST_TX[i])
                tx_nodata_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b10010 && CAT_INFO_MASK[i][0] && CAT_DEST_TX[i])
                rx_nodata_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b11011 && CAT_INFO_MASK[i][0] && CAT_DATA_MASK[i][0] && !CAT_DEST_TX[i])
                tx_data_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b11011 && CAT_INFO_MASK[i][0] && CAT_DATA_MASK[i][0] && CAT_DEST_TX[i])
                rx_data_idx.push_back(i);
        end

        if(tx_nodata_idx.size() == 0 || rx_nodata_idx.size() == 0 ||
            tx_data_idx.size() == 0 || rx_data_idx.size() == 0) begin
            `uvm_fatal(get_full_name(), "one or more queues are empty.")
        end

        // Header-only.        
        sweep_queue(rx_nodata_idx);
        sweep_queue(tx_nodata_idx);
        // Data.
        sweep_queue(rx_data_idx);
        sweep_queue(tx_data_idx);
        
        drain(100);
    endtask

    task sweep_queue(int q[$]);
        int idx;
        bit cp, dp;
        int cat_idx;
        tx_rx_item itm;
        bit target_cp[2] = '{1'b0, 1'b1};
        bit target_dp[2] = '{1'b0, 1'b1};
        bit[15:0] target_info[4] = '{'b0, 16'hFFFF, 'b1, 'b0};
        bit[63:0] target_data[4] = '{1'b0, 64'hFFFF_FFFF_FFFF_FFFF, 'b1, 'b0};

        foreach (target_cp[i]) begin
            foreach(target_dp[j]) begin
                foreach(target_info[k]) begin
                    foreach(target_data[m]) begin
                        idx = $urandom_range(0, q.size() - 1);
                        cat_idx = q[idx];
                        itm = make_msg(cat_idx);
                        itm.info = (k == 3)? $urandom_range(16'hFFFF, 0) : target_info[k];
                        itm.data = (m == 3)? {$urandom(), $urandom()} : target_data[m];
                        cp = 1'b1 ^ (^CAT_KEY[cat_idx]) ^ (^itm.info);
                        dp = ^itm.data;
                        if(cp != target_cp[i]) begin
                            itm.info[0] = ~itm.info[0];
                        end
                        if(dp != target_dp[j]) begin
                            itm.data[0] = ~itm.data[0];
                        end
                        itm.gap = 12;
                        itm.hold = 13;
                        send(itm);
                    end
                end
            end
        end
    endtask
endclass