//----------------------------------------------------------------------
// This scoreboard architecture just connects sub-components. 
// Since the scoreboard only declares analysis_exports and not 
//   analysis_imp ports, no write methods are required, just 
//   connections.
//----------------------------------------------------------------------

class ing_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(ing_scoreboard)

  ing_predictor prd;
  ing_comparator tx_cmp;
  ing_comparator rx_cmp;

  uvm_analysis_export #(phylink_seq_item) sent_ap;
  uvm_analysis_export #(delivered_msg) act_tx_ap;
  uvm_analysis_export #(delivered_msg) act_rx_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction 

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    prd =  ing_predictor::type_id::create("prd", this);
    tx_cmp = ing_comparator::type_id::create("tx_cmp", this);
    rx_cmp = ing_comparator::type_id::create("rx_cmp", this);

    sent_ap = new("sent_ap", this);
    act_tx_ap = new("act_tx_ap", this);
    act_rx_ap = new("act_rx_ap", this);
  endfunction

  function void connect_phase( uvm_phase phase ); 
    // Connect predictor & comparator to respective analysis exports
    sent_ap.connect(prd.analysis_export);
    prd.exp_tx_ap.connect(tx_cmp.exp_ap);
    prd.exp_rx_ap.connect(rx_cmp.exp_ap);
    act_tx_ap.connect(tx_cmp.act_ap);
    act_rx_ap.connect(rx_cmp.act_ap);
  endfunction 

    task run_phase(uvm_phase phase);
    super.run_phase(phase);
    if (prd.ltsm_vif == null) begin
      `uvm_fatal(get_full_name(), "LTSM VIF not connected")
      return;
    end

    forever begin
      @(posedge prd.ltsm_vif.i_reset);
      tx_cmp.flush();
      rx_cmp.flush();
      @(negedge prd.ltsm_vif.i_reset);
      tx_cmp.flush();
      rx_cmp.flush();
    end
  endtask
  
endclass
