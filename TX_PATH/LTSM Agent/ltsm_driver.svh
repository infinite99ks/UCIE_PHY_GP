class ltsm_driver extends uvm_driver #(ltsm_seq_item);
  `uvm_component_utils(ltsm_driver)

  virtual ltsm_if vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    ltsm_seq_item tr;
    ltsm_seq_item rsp;
    initialize();
    forever begin
      `uvm_info("DEBUG: Driver Run",  "... getting next item ...", UVM_FULL)
      seq_item_port.get_next_item(tr);
      drive_item(tr,rsp);
      seq_item_port.item_done(rsp);
      `uvm_info("DEBUG: Driver Run",     "... next item done ...", UVM_FULL)
    end
  endtask


  virtual task initialize ();
    `uvm_info("INIT", "Initialize (time @0)", UVM_HIGH)
    vif.driver_cb.i_tx_encoding <= ENC_RESET;
    vif.driver_cb.i_lane_map_code <=  DEGRADE_TO_0_15_LANES; 
    vif.driver_cb.i_halfrate <= DIFFERENTAIL_CLOCK;
    vif.driver_cb.reset <= 1'b1;
    @vif.driver_cb;         
  endtask

  virtual task drive_item (ltsm_seq_item tr,  output ltsm_seq_item rsp);
    ltsm_seq_item resp;
    `uvm_info("drive_item", tr.convert2string(), UVM_FULL)
    if (!$cast(resp, tr.clone())) `uvm_fatal("DRVI", "cast to resp failed")
    resp.set_id_info(tr);
    vif.driver_cb.i_tx_encoding <= tr.i_tx_encoding;
    vif.driver_cb.i_lane_map_code <=  tr.i_lane_map_code; 
    vif.driver_cb.i_halfrate <= tr.i_halfrate;
    vif.driver_cb.reset <= tr.reset;
    @vif.driver_cb;    
    // Wait until o_tx_done is asserted on the clocking block
    @vif.driver_cb;
    while (vif.driver_cb.o_tx_done !== 1'b1) begin
      @vif.driver_cb;
    end

    resp.o_tx_done = vif.driver_cb.o_tx_done;
    rsp = resp;
  endtask
endclass