class ltsm_seq_item extends uvm_sequence_item;
  `uvm_object_utils(ltsm_seq_item)

  typedef enum {
      RESET,
      SET_INIT_START,
      PULSE_TIMER,
      WAIT_READY
  } ltsm_operation_e;

  ltsm_operation_e   operation;
  int unsigned reset_cycles; // Set in the sequence when operation is RESET.
  bit          init_start;

  // Signals sampled by the monitor.
  logic i_reset;
  logic i_sb_init_start;
  logic i_timer_1ms;
  logic o_sb_ready;

  function new (string name="ltsm_seq_item");
    super.new(name);
  endfunction

  //commented for now to compile code

//   function void do_copy(uvm_object rhs);
//     seq_item tr;
//     if(!$cast(tr, rhs)) `uvm_fatal("trans1", "ILLEGAL do_copy() cast")
//     super.do_copy(rhs);

//     //// CODE TO BE EDITED ////
//     dout  = tr.dout;
//     din   = tr.din;
//     rst_n = tr.rst_n;
//     //// CODE TO BE EDITED ////
    
//   endfunction

//   function bit do_compare(uvm_object rhs, uvm_comparer comparer);
//     seq_item tr;
//     bit    eq;
//     if(!$cast(tr, rhs)) `uvm_fatal("trans1", "ILLEGAL do_compare() cast")
//     //// CODE TO BE EDITED ////
//     eq  = super.do_compare(rhs, comparer);
//     eq &= (dout === tr.dout);
//     //// CODE TO BE EDITED ////
//     return(eq);
//   endfunction

//   function void do_print(uvm_printer printer);
//     $display("\n\n\t\t*** print() and sprint() are not implemented ",
//              "for this transaction type ***\n\n");
//   endfunction

//   virtual function string input2string();
//   //// CODE TO BE EDITED ////
//     return($sformatf("din=%4h  rst_n=%b", 
//                       din,     rst_n));
//   //// CODE TO BE EDITED ////
//   endfunction

//   virtual function string output2string();
//   //// CODE TO BE EDITED ////
//     return($sformatf("dout=%4h", dout));
//   //// CODE TO BE EDITED ////
//   endfunction

//   virtual function string convert2string();
//     return({input2string(), "  ", output2string()});
//   endfunction
endclass
