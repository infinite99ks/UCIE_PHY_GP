class ltsm_agent extends uvm_agent;
  `uvm_component_utils(ltsm_agent)
                                                                                
  // is_active flag declaration inherited from uvm_agent
  // uvm_active_passive_enum is_active = UVM_ACTIVE;

  virtual ltsm_if vif;  // ltsm_if is the interface handle will be defined in top level testbench and passed to the agent via uvm_config_db or uvm_resource_db

  uvm_analysis_port #(ltsm_seq_item) ap;
  ltsm_driver     drv;
  ltsm_monitor    mon;
  ltsm_sequencer  sqr;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (is_active == UVM_ACTIVE) begin
      drv =    ltsm_driver::type_id::create("drv", this);
      sqr = ltsm_sequencer::type_id::create("sqr", this);
    end
    mon   =   ltsm_monitor::type_id::create("mon", this);
    ap    = new("ap", this);
    get_vif();
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (is_active == UVM_ACTIVE) begin
      drv.seq_item_port.connect(sqr.seq_item_export);
      drv.vif = vif;
    end
    mon.ap.connect(ap);
    mon.vif = vif;
  endfunction

  function void get_vif();
    string passwd = get_full_name();
    if(!uvm_resource_db#(virtual ltsm_if)::read_by_name(passwd, "ltsm_vif", vif, this))
        `uvm_fatal("NOVIF",{"virtual interface must be set for:", passwd,".ltsm_vif"})
  endfunction

   //------------------------------------------------------------------------- 
   // The environment will call this agnt.get_sequencer() method to retrieve 
   //     the sequncer handle from this agent. 
   //------------------------------------------------------------------------- 
  
  function uvm_sequencer_base get_sequencer(); 
    return sqr; 
  endfunction 
endclass