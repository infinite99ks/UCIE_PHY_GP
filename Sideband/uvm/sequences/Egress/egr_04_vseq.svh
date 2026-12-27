//Reserved bits in this testcase are driven deliberately

class egr_04_vseq extends egr_base_vseq;
    `uvm_object_utils(egr_04_vseq)

    function new (string name = "egr_04_vseq");
        super.new(name);
    endfunction

    task body();
        int tx_nodata_idx[$];
        int tx_data_idx[$];
        int rx_nodata_idx[$];
        int rx_data_idx[$];

        super.body();
           
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010 && !CAT_DEST_TX[i]) tx_nodata_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b10010 && CAT_DEST_TX[i]) rx_nodata_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b11011 && !CAT_DEST_TX[i]) tx_data_idx.push_back(i);
            else if(CAT_KEY[i][4: 0] == 5'b11011 && CAT_DEST_TX[i]) rx_data_idx.push_back(i);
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
        int cat_idx;
        bit[15:0] info;

        idx = $urandom_range(0, q.size() - 1);
        cat_idx = q[idx];
        send_info(cat_idx, 'b0);
        send_info(cat_idx, 16'hFFFF);
        for(int b = 0; b < 16; b++) begin
            info = 16'h1 << b;
            send_info(cat_idx, info);
        end
        repeat(10) begin
            idx = $urandom_range(0, q.size() - 1);
            cat_idx = q[idx];
            send_info(cat_idx, $urandom_range(16'hFFFF, 0));
        end
    endtask

    task send_info(int idx, bit[15:0] info);
        tx_rx_item itm;
        itm = make_msg(idx);
        itm.info = info;
        itm.hold = 12;
        itm.gap = 13;
        send(itm);
    endtask
endclass