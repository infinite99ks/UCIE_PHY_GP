class ltsm_seq_item extends uvm_sequence_item; 
  `uvm_object_utils(ltsm_seq_item)

    rand logic                reset;
    rand ltsm_encodings_e     i_tx_encoding;
    rand ltsm_map_encodings_e i_lane_map_code;
    rand half_rate_enable_e   i_halfrate;
    logic                     o_tx_done;

  function new (string name="ltsm_seq_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    ltsm_seq_item tr;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);
    o_tx_done       = tr.o_tx_done;
    i_tx_encoding   = tr.i_tx_encoding;
    i_lane_map_code = tr.i_lane_map_code;
    i_halfrate      = tr.i_halfrate;
    reset           = tr.reset;
  endfunction

  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    ltsm_seq_item tr;
    bit    eq;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_compare() cast")
    eq  = super.do_compare(rhs, comparer);
    eq &= (o_tx_done === tr.o_tx_done);
    return(eq);
  endfunction

  function void do_print(uvm_printer printer);
    $display("\n\n\t\t*** print() and sprint() are not implemented ",
             "for this transaction type ***\n\n");
  endfunction

  virtual function string input2string();
    return($sformatf("i_tx_encoding=%h   i_lane_map_code=%h   i_halfrate=%b   reset=%b ",
                      i_tx_encoding,i_lane_map_code,i_halfrate,reset));
  endfunction

  virtual function string output2string();
    return($sformatf("o_tx_done=%h", o_tx_done));
  endfunction

  virtual function string convert2string();
    return({input2string(), "  ", output2string()});
  endfunction

  //------------------------Constraints------------------------
endclass