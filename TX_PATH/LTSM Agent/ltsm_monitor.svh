class ltsm_monitor extends uvm_monitor;
  `uvm_component_utils(ltsm_monitor)

  virtual ltsm_if vif;

  uvm_analysis_port #(ltsm_seq_item) ap;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    ltsm_seq_item tr;
    @vif.monitor_cb;
    forever begin
      sample_dut(tr);
      ap.write(tr);
    end
  endtask

  task sample_dut (output ltsm_seq_item tr);
    ltsm_seq_item t;
    t = ltsm_seq_item::type_id::create("t");

    @vif.monitor_cb; // #1step at t1: captures the encoding active during [t0, t1]
    t.i_tx_encoding   = ltsm_encodings_e'(vif.monitor_cb.i_tx_encoding);
    t.i_lane_map_code = ltsm_map_encodings_e'(vif.monitor_cb.i_lane_map_code);
    t.i_halfrate      = half_rate_enable_e'(vif.monitor_cb.i_halfrate);
    t.reset           = vif.monitor_cb.reset;
    t.o_tx_done       = vif.monitor_cb.o_tx_done;
    tr      = t;
    `uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
  endtask
endclass