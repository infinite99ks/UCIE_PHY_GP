class egr_01_vseq extends egr_base_vseq;
    `uvm_object_utils(egr_01_vseq)

    function new (string name = "egr_01_vseq");
        super.new(name);
    endfunction

    task body();
        int indices[$]; // Indices of the header messages.
        tx_rx_item itm;
        super.body();
        
        foreach(CAT_KEY[i]) begin
            if(CAT_KEY[i][4: 0] == 5'b10010) begin
                indices.push_back(i); // Pushing back the header message index.
            end
        end
        if(indices.size() != CAT_N_NODATA) begin
            `uvm_fatal(get_full_name(), "Header-only messages count does not match!")
        end

        indices.push_back(CAT_N);
        indices.push_back(CAT_N + 1);
        indices.shuffle();

        foreach (indices[i]) begin
            itm = make_msg(indices[i]);
            send(itm);
        end
        drain(1000);
    endtask
endclass