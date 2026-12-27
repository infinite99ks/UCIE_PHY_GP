//Reserved bits in this testcase are driven deliberately

class egr_02_vseq extends egr_base_vseq;
    `uvm_object_utils(egr_02_vseq)

    function new (string name = "egr_02_vseq");
        super.new(name);
    endfunction

    task body();
        int indices[$]; // Indices of the data messages.
        int idx;
        bit[63: 0] data;
        tx_rx_item itm;

        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b11011) begin
                indices.push_back(i); // Pushing back the data message index.
            end
        end

        if(indices.size() != CAT_N_DATA) begin
            `uvm_fatal(get_full_name(), "The count of DATA messages doesn't equal CAT_N_DATA")
        end

        foreach(indices[i]) begin
            idx = indices[i];
            // All 0s.
            send_val(idx, 0);

            // All 1s.
            send_val(idx, 64'hFFFF_FFFF_FFFF_FFFF);

            // Walking-1 on data bits.
            for(int b = 0; b < 64; b++) begin
                data = 64'h1 << b;
                send_val(idx, data);
            end

            // Walking-0 on data bits.
            for(int b = 0; b < 64; b++) begin
                data = ~(64'h1 << b);
                send_val(idx, data);
            end

            // 10 random values.
            repeat(10) begin
                itm = make_msg(idx);
                if (!itm.randomize(data)) begin
                    `uvm_fatal(get_full_name(), "DATA RANDOMIZATION FAILED")
                end
                itm.hold = 12;
                itm.gap = 13;
                send(itm);
            end
        end
        drain(300);

    endtask

    task send_val(int idx, bit[63: 0] data);
        tx_rx_item itm;
        itm = make_msg(idx);
        itm.data = data;
        itm.hold = 12;
        itm.gap = 13;
        send(itm);
    endtask
endclass