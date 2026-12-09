//----------------------------------------------------------------------
// This File: trans1.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//
// Includes do_copy() / do_compare() templated version of transaction
//----------------------------------------------------------------------

class rdi_seq_item extends uvm_sequence_item; 
  `uvm_object_utils(rdi_seq_item)
  
  // logic i_reset;
  rand logic                     i_lp_irdy;
  rand logic                     i_lp_valid;
  rand logic [2:0]               i_lane_map_code;
  rand logic [2047:0]            i_lp_data;
  logic                          i_reset;
  logic                          o_pl_trdy;

  function new (string name="rdi_seq_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    rdi_seq_item tr;
    if(!$cast(tr, rhs)) `uvm_fatal("rdi_seq_item", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);
    i_reset = tr.i_reset;
    i_lp_irdy= tr.i_lp_irdy;
    i_lp_valid= tr.i_lp_valid;
    i_lane_map_code= tr.i_lane_map_code;
    i_lp_data= tr.i_lp_data;
    o_pl_trdy= tr.o_pl_trdy;
  endfunction

  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    rdi_seq_item tr;
    bit    eq;
    if(!$cast(tr, rhs)) `uvm_fatal("rdi_seq_item", "ILLEGAL do_compare() cast")
    eq  = super.do_compare(rhs, comparer);
    eq &= (o_pl_trdy === tr.o_pl_trdy);
    return(eq);
  endfunction

  virtual function string input2string();
    return($sformatf("i_reset=%b, i_lane_map_code=%b, i_lp_irdy=%b, i_lp_valid=%b, i_lp_data=%h", 
                      i_reset, i_lane_map_code, i_lp_irdy, i_lp_valid, i_lp_data));
  endfunction

  virtual function string output2string();
    return($sformatf("o_pl_trd=%b", o_pl_trdy));
  endfunction

  virtual function string convert2string();
    return({input2string(), "  ", output2string()});
  endfunction
endclass
