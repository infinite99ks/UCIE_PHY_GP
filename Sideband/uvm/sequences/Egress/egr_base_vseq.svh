class egr_base_vseq extends sb_base_vseq;
    `uvm_object_utils(egr_base_vseq)

    function new(string name = "egr_base_vseq");
        super.new(name);
    endfunction

    function tx_rx_item make_msg(int unsigned idx);
        tx_rx_item itm = tx_rx_item::type_id::create("itm");
        //This method adds two cases with enc = 9'h189 because it is not in CAT_ENC 
        if(idx==CAT_N) begin
            itm.side = TX;
            if (!itm.randomize() with {enc == 9'h189; req == 1'b1; rsp == 1'b0;
                                        info == 0;}) begin
            `uvm_fatal(get_full_name(), "RANDOMIZING FAILED")
            end
        end
        else if(idx==CAT_N+1) begin
            itm.side = RX;
            if (!itm.randomize() with {enc == 9'h189; req == 1'b0; rsp == 1'b1;
                                        info == 0;}) begin
            `uvm_fatal(get_full_name(), "RANDOMIZING FAILED")
            end
        end
        else if(idx < CAT_N) begin
            //Destination is inversed from Egress point of view
            itm.side = (CAT_DEST_TX[idx]) ? RX : TX;
            if (!itm.randomize() with {enc == CAT_ENC[local::idx]; 
                                    (info & ~CAT_INFO_MASK[local::idx]) == 0; 
                                    req == CAT_IS_REQ[local::idx];
                                    rsp != CAT_IS_REQ[local::idx];}) begin
                `uvm_fatal(get_full_name(), "RANDOMIZING FAILED")
            end
        end
        else begin
            `uvm_fatal(get_full_name(), "INVALID INDEX")
        end
        return itm;
    endfunction

    task send(tx_rx_item itm);
        start_item(itm, -1, (itm.side == TX) ? tx_sqr : rx_sqr);
        finish_item(itm);
    endtask

    task send_both(tx_rx_item tx_itm, tx_rx_item rx_itm);
        if(!(tx_itm.side == TX && rx_itm.side == RX)) begin
            `uvm_error(get_full_name(), {"WRONG ARGUMENTS: ", tx_itm.convert2string(), " and ",rx_itm.convert2string()})
            return;
        end
        fork
            send(tx_itm);
            send(rx_itm);
        join
    endtask

    task drain(int unsigned cycles);
        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, cycles);
    endtask
endclass