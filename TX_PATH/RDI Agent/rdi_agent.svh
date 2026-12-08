class rdi_agent extends uvm_agent;
  `uvm_component_utils(rdi_agent)
                                                                                
  // is_active flag declaration inherited from uvm_agent
  // uvm_active_passive_enum is_active = UVM_ACTIVE;

  virtual rdi_if vif;

  uvm_analysis_port #(rdi_seq_item) ap;
  rdi_driver     drv;
  rdi_monitor    mon;
  rdi_sequencer  sqr;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (is_active == UVM_ACTIVE) begin
      drv =    rdi_driver::type_id::create("drv", this);
      sqr = rdi_sequencer::type_id::create("sqr", this);
    end
    mon   =   rdi_monitor::type_id::create("mon", this);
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
    if(!uvm_resource_db#(virtual rdi_if)::read_by_name(passwd, "rdi_vif", vif, this))
        `uvm_fatal("NOVIF",{"virtual interface must be set for:", passwd,".rdi_vif"})
  endfunction

   //------------------------------------------------------------------------- 
   // The environment will call this agnt.get_sequencer() method to retrieve 
   //     the sequncer handle from this agent. 
   //------------------------------------------------------------------------- 
  
  function uvm_sequencer_base get_sequencer(); 
    return sqr; 
  endfunction 

endclass
