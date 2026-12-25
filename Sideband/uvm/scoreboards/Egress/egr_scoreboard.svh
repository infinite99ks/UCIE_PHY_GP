class egr_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(egr_scoreboard)

  egr_predictor tx_prd;
  egr_predictor rx_prd;
  egr_comparator cmp;

  uvm_analysis_export #(tx_rx_item) tx_ap;
  uvm_analysis_export #(tx_rx_item) rx_ap;
  uvm_analysis_export #(phylink_burst_item) act_ap;

  virtual ltsm_bfm ltsm_vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction 

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tx_prd =  egr_predictor::type_id::create("tx_prd", this);
    rx_prd =  egr_predictor::type_id::create("rx_prd", this);
    cmp = egr_comparator::type_id::create("cmp", this);

    tx_ap = new("tx_ap", this);
    rx_ap = new("rx_ap", this);
    act_ap = new("act_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase); 
    // Connect predictor & comparator to respective analysis exports
    tx_ap.connect(tx_prd.analysis_export);
    rx_ap.connect(rx_prd.analysis_export);
    tx_prd.exp_phylink_ap.connect(cmp.exp_tx_ap);
    rx_prd.exp_phylink_ap.connect(cmp.exp_rx_ap);
    act_ap.connect(cmp.act_ap);
  endfunction 

  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    if(ltsm_vif == null) begin
      `uvm_fatal(get_full_name(), "LTSM VIF not connected")
       return;
    end

    forever begin
      @(posedge ltsm_vif.i_reset);
      cmp.flush();
      @(negedge ltsm_vif.i_reset);
      cmp.flush();
    end
  endtask
endclass
