//----------------------------------------------------------------------
// This File: tb_driver.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class rdi_driver extends uvm_driver #(rdi_seq_item);
  `uvm_component_utils(rdi_driver)

  virtual rdi_if vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    rdi_seq_item tr;
    rdi_seq_item rsp;
    initialize();
    forever begin
      `uvm_info("DEBUG: Driver Run",  "... getting next item ...", UVM_FULL)
      seq_item_port.get_next_item(tr);
      drive_item(tr,rsp);
      rsp.set_id_info(tr);
      seq_item_port.item_done(rsp);
      `uvm_info("DEBUG: Driver Run",     "... next item done ...", UVM_FULL)
    end
  endtask

  
  virtual task initialize (); // @0 - Does not use clocking block
    `uvm_info("INIT", "Initialize (time @0)", UVM_HIGH)
    vif.drv_cb.i_lp_irdy       <= 1'b0;
    vif.drv_cb.i_lp_valid      <= 1'b0;
    vif.drv_cb.i_lp_data       <= '0;
    vif.drv_cb.i_lane_map_code <= 3'b011;
    @vif.drv_cb;         // @(posedge vif.clk); 
  endtask
  
  
  virtual task drive_item (input rdi_seq_item tr, output rdi_seq_item rsp);
    rdi_seq_item resp;
    `uvm_info("drive_item", tr.input2string(), UVM_FULL)
    if(!$cast(resp,tr.clone())) `uvm_fatal("DRVI", "cast to resp failed")
    vif.drv_cb.i_lane_map_code <= tr.i_lane_map_code;
    vif.drv_cb.i_lp_data <= tr.i_lp_data;
    vif.drv_cb.i_lp_irdy <= tr.i_lp_irdy;
    vif.drv_cb.i_lp_valid <= tr.i_lp_valid;
    @vif.drv_cb;         // @(posedge vif.clk); 
    // copy all outputs at end of cycle to resp 
    resp.o_pl_trdy= vif.drv_cb.o_pl_trdy;
    rsp= resp; // copy resp handle to drive_item rsp output handle 
  endtask
  
endclass
