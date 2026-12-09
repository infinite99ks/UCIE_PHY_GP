class seq_item extends uvm_sequence_item; 
  `uvm_object_utils(seq_item)
  
  //// CODE TO BE EDITED ////
  logic [15:0] dout;    // outputs not randomized
  rand bit   [15:0] din;
  rand bit          rst_n;
  //// CODE TO BE EDITED ////

  function new (string name="trans1");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    seq_item tr;
    if(!$cast(tr, rhs)) `uvm_fatal("trans1", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);

    //// CODE TO BE EDITED ////
    dout  = tr.dout;
    din   = tr.din;
    rst_n = tr.rst_n;
    //// CODE TO BE EDITED ////
    
  endfunction

  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    seq_item tr;
    bit    eq;
    if(!$cast(tr, rhs)) `uvm_fatal("trans1", "ILLEGAL do_compare() cast")
    //// CODE TO BE EDITED ////
    eq  = super.do_compare(rhs, comparer);
    eq &= (dout === tr.dout);
    //// CODE TO BE EDITED ////
    return(eq);
  endfunction

  function void do_print(uvm_printer printer);
    $display("\n\n\t\t*** print() and sprint() are not implemented ",
             "for this transaction type ***\n\n");
  endfunction

  virtual function string input2string();
  //// CODE TO BE EDITED ////
    return($sformatf("din=%4h  rst_n=%b", 
                      din,     rst_n));
  //// CODE TO BE EDITED ////
  endfunction

  virtual function string output2string();
  //// CODE TO BE EDITED ////
    return($sformatf("dout=%4h", dout));
  //// CODE TO BE EDITED ////
  endfunction

  virtual function string convert2string();
    return({input2string(), "  ", output2string()});
  endfunction
endclass
