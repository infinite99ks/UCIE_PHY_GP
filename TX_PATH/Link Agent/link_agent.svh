//----------------------------------------------------------------------
// This File: link_agent.sv
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//----------------------------------------------------------------------

class link_agent extends uvm_agent;
	`uvm_component_utils(link_agent)
																					
	// is_active flag declaration inherited from uvm_agent
	// uvm_active_passive_enum is_active = UVM_ACTIVE;

	virtual link_if link_vif;
	virtual ltsm_if ltsm_vif;

	uvm_analysis_port #(link_seq_item) ap;
	link_monitor    mon;

	function new (string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	virtual function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		// if (is_active == UVM_ACTIVE) begin
		// drv =    link_driver::type_id::create("drv", this);
		// sqr = link_sequencer::type_id::create("sqr", this);
		// end
		mon   =   link_monitor::type_id::create("mon", this);
		ap    = new("ap", this);
		get_vif();
	endfunction

	virtual function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		// if (is_active == UVM_ACTIVE) begin
		// drv.seq_item_port.connect(sqr.seq_item_export);
		// drv.vif = vif;
		// end
		mon.ap.connect(ap);
		mon.link_vif = link_vif;
		mon.ltsm_vif = ltsm_vif;
	endfunction

	function void get_vif();
		string passwd = get_full_name();
		if(!uvm_resource_db#(virtual link_if)::read_by_name(passwd, "link_vif", link_vif, this))
			`uvm_fatal("NOVIF",{"virtual interface must be set for:", passwd,".link_vif"})
		if (!uvm_resource_db#(virtual ltsm_if)::read_by_name(passwd, "ltsm_vif", ltsm_vif, this))
    		`uvm_fatal("NOVIF", "ltsm_vif not found")
	endfunction

	//---------------------------------------------------------------------------
	// Could also replace above uvm_resource_db command with one of the 
	// following commands
	//---------------------------------------------------------------------------
	//if(!uvm_config_db#(virtual dut_if)::get(this, "", "vif", vif))
	//if(!uvm_resource_db#(virtual dut_if)::read_by_type(passwd,        vif, this))
endclass
