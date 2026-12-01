class ltsm_driver extends uvm_driver #(ltsm_seq_item);
  `uvm_component_utils(ltsm_driver)

  virtual ltsm_if vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    ltsm_seq_item tr;
    initialize();
    forever begin
      `uvm_info("DEBUG: Driver Run",  "... getting next item ...", UVM_FULL)
      seq_item_port.get_next_item(tr);
      drive_item(tr);
      seq_item_port.item_done();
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

  virtual task drive_item (ltsm_seq_item tr);
    `uvm_info("drive_item", tr.convert2string(), UVM_FULL)
    vif.driver_cb.i_tx_encoding <= tr.i_tx_encoding;
    vif.driver_cb.i_lane_map_code <=  tr.i_lane_map_code; 
    vif.driver_cb.i_halfrate <= tr.i_halfrate;
    vif.driver_cb.reset <= tr.reset;
    @vif.driver_cb;        
  endtask
endclass