`ifndef SB_ENV_SVH
`define SB_ENV_SVH

class env extends uvm_env;
  `uvm_component_utils(env)

  tb_agent      agnt;
  phylink_agent        phy_agnt;
  tx_rx_agent#(virtual tx_bfm, TX) tx_agt;
  tx_rx_agent#(virtual rx_bfm, RX) rx_agt;
  ing_scoreboard ing_sbd;
  ing_cover ing_cov;
  ie_cover ie_cov;
  ing_clk_cover clk_cov;
  sbinit_cover sbinit_cov;
  //tb_cover      cov;
  sb_virtual_sequencer vseqr; // Virtual Sequencer.
  egr_scoreboard egr_sbd;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agnt =      tb_agent::type_id::create("agnt", this);
    phy_agnt = phylink_agent::type_id::create("phy_agnt", this);
    tx_agt = tx_rx_agent#(virtual tx_bfm, TX)::type_id::create("tx_agt", this);
    rx_agt = tx_rx_agent#(virtual rx_bfm, RX)::type_id::create("rx_agt", this);
    ing_sbd = ing_scoreboard::type_id::create("ing_sbd", this);
    ing_cov = ing_cover::type_id::create("ing_cov", this);
    egr_sbd = egr_scoreboard::type_id::create("egr_sbd", this);
    ie_cov = ie_cover::type_id::create("ie_cov", this);
    clk_cov = ing_clk_cover::type_id::create("clk_cov", this);
    sbinit_cov = sbinit_cover::type_id::create("sbinit_cov", this);
    if(!uvm_resource_db#(virtual tx_bfm)::read_by_name(get_full_name(), "vif", tx_agt.vif, this)) begin
      `uvm_fatal(get_full_name(), "Can't resolve tx_agt VIF.")
    end

    if(!uvm_resource_db#(virtual rx_bfm)::read_by_name(get_full_name(), "vif", rx_agt.vif, this)) begin
      `uvm_fatal(get_full_name(), "Can't resolve rx_agt VIF.")
    end
    vseqr = sb_virtual_sequencer::type_id::create("vseqr", this);
    // agnt_mon.is_active = UVM_PASSIVE;
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    vseqr.ltsm_sqr    = agnt.sqr;
    vseqr.phylink_sqr = phy_agnt.sqr;
    vseqr.tx_sqr = tx_agt.sqr;
    vseqr.rx_sqr = rx_agt.sqr;
    ing_sbd.prd.ltsm_vif = agnt.vif;
    phy_agnt.sent_ap.connect(ing_sbd.sent_ap);
    tx_agt.mon.output_ap.connect(ing_sbd.act_tx_ap);
    rx_agt.mon.output_ap.connect(ing_sbd.act_rx_ap);
    egr_sbd.ltsm_vif = agnt.vif;
    phy_agnt.output_ap.connect(egr_sbd.act_ap);
    tx_agt.mon.input_ap.connect(egr_sbd.tx_ap);
    rx_agt.mon.input_ap.connect(egr_sbd.rx_ap);
    phy_agnt.sent_ap.connect(ing_cov.sent_imp);
    tx_agt.mon.output_ap.connect(ing_cov.tx_imp);
    rx_agt.mon.output_ap.connect(ing_cov.rx_imp);
    phy_agnt.sent_ap.connect(clk_cov.clk_sent_imp);
    uvm_config_db#(ie_cover)::set(null, "*", "ie_cov", ie_cov);
    // sbd.prd.ltsm_vif = agnt.vif;
    // agnt.ap.connect(sbd.axp);
    // agnt.ap.connect(cov.analysis_export);
  endfunction
endclass

`endif