class tx_rx_item extends uvm_sequence_item; 
  `uvm_object_utils(tx_rx_item)

    rand handshake_style_e handshake;
    rand bit simultaneous;
    side_e side;
    rand bit req;
    rand bit rsp;
    rand logic[63:0] data;
    rand logic[8:0] enc;
    rand logic[15:0] info;
    rand int unsigned hold;
    rand int unsigned gap;
    rand int unsigned delay;

    constraint nominal {(handshake == NOMINAL) ->
                        {hold == 2; gap inside {[2:8]};}}
    constraint long_hold {(handshake == LONG_HOLD) ->
                        {hold == 20; gap inside {[2:8]};}}
    constraint minimum_gap {(handshake == MINIMUM_GAP) ->
                        {hold == 2; gap == 0; delay == 0;}}
    constraint handshake_dist{handshake dist {NOMINAL:=20, MINIMUM_GAP:=5, LONG_HOLD:=5};}

    constraint c_simultaneous {(simultaneous == 1'b1) ->
                        {rsp == 1'b1; req == 1'b1;}}
    constraint non_simultaneous {(simultaneous == 1'b0) -> { soft (rsp != req); }}
    constraint simultaneous_dist{simultaneous dist {0:=19, 1:=1};}

    constraint c_delay{soft delay == 0;}

    constraint solver_order{solve handshake before hold, gap;
                            solve simultaneous before req, rsp;}
    
    function new (string name="tx_rx_item");
        super.new(name);
    endfunction

    function void do_copy(uvm_object rhs);
        tx_rx_item tr;
        if(!$cast(tr, rhs)) `uvm_fatal("tx_rx_item", "ILLEGAL do_copy() cast")
        super.do_copy(rhs);
        handshake = tr.handshake;
        simultaneous = tr.simultaneous;
        side = tr.side;
        req = tr.req;
        rsp = tr.rsp;
        data = tr.data;
        enc = tr.enc;
        info = tr.info;
        hold = tr.hold;
        gap = tr.gap; 
        delay = tr.delay;
    endfunction

    virtual function string input2string();
        string s;
        $sformat(s, "FIELDS: HANDSHAKE: %0s | SIMULTANEOUS: %0b | SIDE: %0s | REQ: %0b | RSP: %0b | DATA: %0h | ENCODING: %0h | INFO: %0h | HOLD: %0d | GAP: %0d | DELAY: %0d",
          handshake.name(), simultaneous, side.name(), req, rsp, data, enc, info, hold, gap, delay);
        return s;
    endfunction

    virtual function string convert2string();
      return  input2string();
    endfunction
endclass