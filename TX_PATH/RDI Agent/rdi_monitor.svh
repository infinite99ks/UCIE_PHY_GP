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
    rdi_seq_item seq_item;
    //---------------------------------------
    forever begin
      sample_dut(seq_item);
      ap.write(seq_item);
    end
  endtask


  task sample_dut (output rdi_seq_item seq_item);
    
    rdi_seq_item item;
    item = rdi_seq_item::type_id::create("item");
    fork
      @(vif.mon_cb);          // normal posedge i_clk_l
      @(posedge vif.i_reset); // async reset even with no clock edge
    join_any
    disable fork;

    item.i_reset= vif.i_reset;
    item.i_lp_irdy       = vif.mon_cb.i_lp_irdy;
    item.i_lp_valid      = vif.mon_cb.i_lp_valid;
    item.i_lp_data       = vif.mon_cb.i_lp_data;
    item.i_lane_map_code = vif.mon_cb.i_lane_map_code;
    item.o_pl_trdy       = vif.mon_cb.o_pl_trdy;

    seq_item = item;
    `uvm_info("sample_dut", seq_item.convert2string(), UVM_FULL)
  endtask
endclass
