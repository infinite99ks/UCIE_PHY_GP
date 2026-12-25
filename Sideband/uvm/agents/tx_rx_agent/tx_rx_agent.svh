class tx_rx_agent #(
  type   VIF  = virtual tx_bfm,
  side_e SIDE = TX
) extends uvm_agent;
  `uvm_component_param_utils(tx_rx_agent #(VIF, SIDE))

  VIF vif;

  tx_rx_sequencer               sqr;
  tx_rx_driver  #(VIF)          drv;
  tx_rx_monitor #(VIF, SIDE)    mon;
  uvm_analysis_port #(delivered_msg) output_ap;
  uvm_analysis_port #(tx_rx_item) input_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon = tx_rx_monitor#(VIF, SIDE)::type_id::create("mon", this);
    input_ap = new("input_ap", this);
    output_ap = new("output_ap", this);
    if (get_is_active() == UVM_ACTIVE) begin
      sqr = tx_rx_sequencer::type_id::create("sqr", this);
      drv = tx_rx_driver#(VIF)::type_id::create("drv", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    mon.vif = vif;
    mon.output_ap.connect(output_ap);
    mon.input_ap.connect(input_ap);
    if (get_is_active() == UVM_ACTIVE) begin
      drv.vif = vif;
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction
endclass
