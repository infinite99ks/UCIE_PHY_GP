class tx_rx_monitor #(
  type   VIF  = virtual tx_bfm.monitor_mp,
  side_e SIDE = TX
) extends uvm_monitor;
  `uvm_component_param_utils(tx_rx_monitor #(VIF, SIDE))

  VIF vif;

  uvm_analysis_port #(delivered_msg) output_ap;
  uvm_analysis_port #(tx_rx_item) input_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    output_ap = new("output_ap", this);
    input_ap = new("input_ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    delivered_msg out_tr;
    tx_rx_item in_tr;
    wait (vif.i_reset === 1'b0);
      fork
      begin
        forever begin
          sample_dut(out_tr);
          output_ap.write(out_tr);
        end
      end
      begin
        forever begin
          sample_input(in_tr);
          input_ap.write(in_tr);
        end
      end
      join
  endtask

  task sample_dut(output delivered_msg out_tr);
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

    out_tr = t;
    `uvm_info("sample_dut", out_tr.convert2string(), UVM_FULL)
  endtask

  task sample_input(output tx_rx_item in_tr);
    tx_rx_item t;
    t = tx_rx_item::type_id::create("t");

    vif.sample_input(
      t.req,
      t.rsp,
      t.enc,
      t.info,
      t.data
    );
    t.simultaneous = (t.rsp && t.req);
    t.side = SIDE;

    in_tr = t;
    `uvm_info("sample_input", in_tr.convert2string(), UVM_FULL)
  endtask
  
endclass
