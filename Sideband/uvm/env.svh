// Ignore the includes for now, a convenience for my linter so it doesn't throw a tantarum.
// Will be removed upon completion.

`ifndef SB_ENV_SVH
`define SB_ENV_SVH

class env extends uvm_env;
  `uvm_component_utils(env)

  tb_agent      agnt;
  phylink_agent        phy_agnt;
  //tb_scoreboard sbd;  //commented for now
  // Functional coverage on the dut-output agent
  //tb_cover      cov;
  sb_virtual_sequencer vseqr; // Virtual Sequencer.

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agnt =      tb_agent::type_id::create("agnt", this);
    phy_agnt = phylink_agent::type_id::create("phy_agnt", this);
    // sbd  = tb_scoreboard::type_id::create("sbd",  this);
    // cov  =      tb_cover::type_id::create("cov",  this);
    vseqr = sb_virtual_sequencer::type_id::create("vseqr", this);
    // agnt_mon.is_active = UVM_PASSIVE;
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    vseqr.ltsm_sqr    = agnt.sqr;
    vseqr.phylink_sqr = phy_agnt.sqr;
    // sbd.prd.ltsm_vif = agnt.vif;
    // agnt.ap.connect(sbd.axp);
    // agnt.ap.connect(cov.analysis_export);
  endfunction
endclass

`endif