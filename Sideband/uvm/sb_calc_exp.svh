function seq_item sb_predictor::sb_calc_exp(seq_item t); 
  // declare static state variables that need 
  // to be saved between function calls

  //// TO BE EDITED ////
  static logic [15:0] ex_dout;
  //// TO BE EDITED ////
   
  seq_item extr = seq_item::type_id::create("extr");
  //---------------------------
  `uvm_info("CALC #1", t.convert2string(), UVM_FULL)

  // copy all sampled inputs & outputs
  extr.copy(t);

  //// TO BE EDITED ////
  // calculate the expected output values
  if      (!extr.rst_n) ex_dout = '0;
  else                  ex_dout = extr.din;

  // overwrite the extr outputs with the calculated 
  //           expected output values
  extr.dout = ex_dout;
  //// TO BE EDITED ////

  `uvm_info("CALC #2", extr.convert2string(), UVM_FULL)
  return(extr);
endfunction
