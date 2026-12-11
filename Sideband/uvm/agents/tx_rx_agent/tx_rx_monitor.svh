class tx_rx_monitor #(
  type   VIF  = virtual tx_bfm.monitor_mp,
  side_e SIDE = TX
) extends uvm_monitor;
  `uvm_component_param_utils(tx_rx_monitor #(VIF, SIDE))

  VIF vif;

  uvm_analysis_port #(delivered_msg) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    delivered_msg tr;
    wait (vif.i_reset === 1'b0);
    forever begin
      sample_dut(tr);
      ap.write(tr);
    end
  endtask

  task sample_dut(output delivered_msg tr);
    delivered_msg t;
    t = delivered_msg::type_id::create("t");

    // Blocks inside BFM until a valid inbound message completes handshake
    vif.sample_delivered(
      t.is_req,
      t.is_rsp,
      t.decoding,
      t.info,
      t.data,
      t.valid,
      t.timestamp
    );
    t.side = SIDE;

    tr = t;
    `uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
  endtask
endclass
