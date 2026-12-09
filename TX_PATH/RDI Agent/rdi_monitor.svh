class rdi_monitor extends uvm_monitor;
  `uvm_component_utils(rdi_monitor)

  virtual rdi_if vif;

  uvm_analysis_port #(rdi_seq_item) ap;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    rdi_seq_item tr;
    //---------------------------------------
    forever begin
      sample_dut(tr);
      ap.write(tr);
    end
  endtask


  task sample_dut (output rdi_seq_item tr);
    
    rdi_seq_item t;
    t = rdi_seq_item::type_id::create("t");
    fork
      @(vif.mon_cb);          // normal posedge i_clk_l
      @(posedge vif.i_reset); // async reset even with no clock edge
    join_any
    disable fork;

    t.i_reset= vif.i_reset;
    t.i_lp_irdy       = vif.mon_cb.i_lp_irdy;
    t.i_lp_valid      = vif.mon_cb.i_lp_valid;
    t.i_lp_data       = vif.mon_cb.i_lp_data;
    t.i_lane_map_code = vif.mon_cb.i_lane_map_code;
    t.o_pl_trdy       = vif.mon_cb.o_pl_trdy;

    tr = t;
    `uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
  endtask
endclass
