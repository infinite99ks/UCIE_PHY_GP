//----------------------------------------------------------------------
// - the predictor only looks at the transaction inputs 
// - the predictor ignores any sampled outputs 
// - the predictor will predict and write the expected output
//----------------------------------------------------------------------
`uvm_analysis_imp_decl(_ltsm_prd)

`uvm_analysis_imp_decl(_rdi_prd)

class sb_predictor extends uvm_component;
  `uvm_component_utils(sb_predictor)

  uvm_analysis_imp_ltsm_prd #(ltsm_seq_item, sb_predictor) imp_ltsm;
  uvm_analysis_imp_rdi_prd #(rdi_seq_item, sb_predictor) imp_rdi;
  // Sends 1 expected active_flit_pkt per accepted RDI flit to cmp.rdi_exp_ap
  // (kept separate from training results_ap so sb_calc_exp path stays unaffected)
  uvm_analysis_port #(active_flit_pkt) rdi_results_ap;

  //goes to the comparator
  uvm_analysis_port #(link_seq_item) results_ap;

  // Persistent predictor state
  ltsm_encodings_e prev_state_enc = ENC_RESET;
  ltsm_encodings_e parent_state_enc = ENC_RESET;

  ltsm_encodings_e cur_state_enc = ENC_RESET;
  ltsm_map_encodings_e cur_map_code = DEGRADE_TO_0_15_LANES;
  ltsm_map_encodings_e latched_map_code = DEGRADE_TO_0_15_LANES;

  bit reversal_applied = 1'b0;
  bit degrade_applied = 1'b0;

  int pattern_counter;
  int iterations_counter;

  // Clock mode and 16-lane PRBS23 scrambler state for ACTIVE flit prediction
  half_rate_enable_e cur_halfrate = DIFFERENTAIL_CLOCK;
  bit [22:0] lfsr_state[0:15];
  logic [63:0] lfsr_pattern[15:0];

  time         last_ltsm_time   = 0;
  time         pending_rdi_time = 0;
  rdi_seq_item pending_rdi_tr   = null;


  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    results_ap = new("results_ap", this);
    imp_ltsm = new("imp_ltsm", this);
    imp_rdi = new("imp_rdi", this);
    rdi_results_ap = new("rdi_results_ap", this);
    ///initial seed load
    reload_lfsr();
  endfunction


  function void write_ltsm_prd(ltsm_seq_item t);
    link_seq_item exp_link_tr;
    cur_halfrate   = t.i_halfrate;
    cur_state_enc  = t.i_tx_encoding;
    cur_map_code   = t.i_lane_map_code;
    last_ltsm_time = $time;

    if (t.reset || t.i_tx_encoding inside {ENC_RESET, ENC_LINKINIT,
                                           ENC_TX_EYE_LFSR_CLEAR, ENC_RX_EYE_LFSR_CLEAR}) begin
      reload_lfsr();
    end

    exp_link_tr = sb_calc_exp(t);
    results_ap.write(exp_link_tr);

    // If RDI arrived first at this same posedge i_clk_l, process it now
    if (pending_rdi_tr != null && pending_rdi_time == $time) begin
      process_rdi(pending_rdi_tr);
      pending_rdi_tr = null;
    end
  endfunction

  function void write_rdi_prd(rdi_seq_item t);
    // Async reset can fire between clock edges: handle immediately
    if (t.i_reset) begin
      reload_lfsr();
      pending_rdi_tr = null;
      return;
    end

    if (last_ltsm_time == $time) begin
      // LTSM already updated for this cycle -> safe to predict immediately
      process_rdi(t);
    end else begin
      // RDI arrived before LTSM at this edge -> wait for write_ltsm_prd()
      pending_rdi_tr   = t;
      pending_rdi_time = $time;
    end
  endfunction

  function void process_rdi(rdi_seq_item t);
    if (cur_state_enc == ENC_ACTIVE && t.i_lp_irdy && t.i_lp_valid && t.o_pl_trdy) begin
      active_flit_pkt exp_flit_pkt = calc_rdi_exp(t);
      if (exp_flit_pkt != null) rdi_results_ap.write(exp_flit_pkt);
    end
  endfunction

  extern function link_seq_item sb_calc_exp(ltsm_seq_item ltsm_tr);
  extern function void calc_impedance(link_seq_item expected);
  extern function bit is_parent_state(ltsm_encodings_e enc);
  extern function void calc_pattern(ltsm_seq_item ltsm_tr, link_seq_item expected);
  extern function void apply_reversal(link_seq_item expected);
  extern function void apply_degrade(ltsm_map_encodings_e i_lane_map_code, link_seq_item expected);

  extern function active_flit_pkt calc_rdi_exp(rdi_seq_item t);
  extern function void reload_lfsr();
  extern function void lfsr_pattern_model();
endclass
