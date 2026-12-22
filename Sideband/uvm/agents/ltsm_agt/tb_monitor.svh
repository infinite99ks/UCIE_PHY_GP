class tb_monitor extends uvm_monitor;
  `uvm_component_utils(tb_monitor)

  virtual ltsm_bfm vif;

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
    //---------------------------------------
    forever begin
      sample_dut(tr);
      ap.write(tr);
    end
  endtask


  task sample_dut (output ltsm_seq_item tr);
    ltsm_seq_item t;
    t = ltsm_seq_item::type_id::create("t");
    
    @vif.cb1;                // @(posedge vif.clk); 

    t.i_reset         = vif.cb1.i_reset;
    t.i_sb_init_start = vif.cb1.i_sb_init_start;
    t.i_timer_1ms     = vif.cb1.i_timer_1ms;
    t.o_sb_ready      = vif.cb1.o_sb_ready;

    tr = t;
    
   `uvm_info("sample_dut", tr.convert2string(), UVM_FULL)
  endtask
endclass
