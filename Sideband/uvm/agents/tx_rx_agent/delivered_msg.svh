class delivered_msg extends uvm_sequence_item; 
  `uvm_object_utils(delivered_msg)
  
    side_e side;
    bit is_req;
    bit is_rsp;
    logic[63:0] data;
    logic[8:0] decoding;
    logic[15:0] info;
    logic valid;
    time timestamp; 
    
    function new (string name="delivered_msg");
        super.new(name);
    endfunction

    function void do_copy(uvm_object rhs);
        delivered_msg tr;
        if(!$cast(tr, rhs)) `uvm_fatal("delivered_msg", "ILLEGAL do_copy() cast")
        super.do_copy(rhs);
        side = tr.side;
        is_req = tr.is_req;
        is_rsp = tr.is_rsp;
        data = tr.data;
        decoding = tr.decoding;
        info = tr.info;
        valid = tr.valid;
        timestamp = tr.timestamp; 
    endfunction

    virtual function string convert2string();
        string s;
        $sformat(s, "FIELDS: SIDE: %0s | REQ: %0b | RSP: %0b | DATA: %0h | DECODING: %0h | INFO: %0h | VALID: %0b | TIMESTAMP: %0t",
          side.name(), is_req, is_rsp, data, decoding, info, valid, timestamp);
        return s;
    endfunction
endclass