`ifndef TB_PKG__SV
`define TB_PKG__SV

`include "CYCLE.sv"

`include "uvm_macros.svh"

// Our BFMs
`include "../bfms/ltsm_bfm.sv"
`include "../bfms/phylink_bfm.sv"
`include "../bfms/rx_bfm.sv"
`include "../bfms/tx_bfm.sv"

// SVAs
`include "svas/sbinit_sva.sv"
`include "svas/ing_sva.sv"
`include "svas/ing_cdc_sva.sv"

package tb_pkg;
  import uvm_pkg::*;

  typedef enum {packet, raw} kind_e; // For phylink agent.
  typedef enum {TX, RX} side_e;
  typedef enum {NOMINAL, LONG_HOLD, MINIMUM_GAP} handshake_style_e;

  // Boilerplate template files.
  //`include "seq_item_temp.svh"
  //`include "tb_cover.svh"

  // Messages catalogue.
  `include "catalogue_gen.svh"
  // LTSM Agent.
  `include "agents/ltsm_agt/ltsm_seq_item.svh"
  `include "agents/ltsm_agt/tb_sequencer.svh"
  `include "agents/ltsm_agt/tb_driver.svh"
  `include "agents/ltsm_agt/tb_monitor.svh"
  `include "agents/ltsm_agt/tb_agent.svh"

  // PHY Link Agent.
  `include "agents/phylink_agt/phylink_seq_item.svh"
  `include "agents/phylink_agt/phylink_sequencer.svh"
  `include "agents/phylink_agt/phylink_driver.svh"
  `include "agents/phylink_agt/phylink_burst_item.svh"
  `include "agents/phylink_agt/phylink_monitor.svh"
  `include "agents/phylink_agt/phylink_agent.svh"

  // Shared TX/RX agent
  `include "agents/tx_rx_agent/tx_rx_item.svh"
  `include "agents/tx_rx_agent/tx_rx_sequencer.svh"
  `include "agents/tx_rx_agent/tx_rx_driver.svh"
  `include "agents/tx_rx_agent/delivered_msg.svh"
  `include "agents/tx_rx_agent/tx_rx_monitor.svh"
  `include "agents/tx_rx_agent/tx_rx_agent.svh"

  // Virtual sequencer, base sequence and sequnces.
  `include "sb_virtual_sequencer.svh"
  `include "sequences/sb_base_vseq.svh"
  `include "sequences/Ingress/ing_base_vseq.svh"
  `include "sequences/Egress/egr_base_vseq.svh"
  `include "sequences/sb_bringup_vseq.svh"
  // SBINIT sequences.
  `include "sequences/SBINIT/sbinit_training_vseq.svh"
  `include "sequences/SBINIT/sbi5_msg_vseq.svh"
  `include "sequences/SBINIT/df1_mode_switch_vseq.svh"
  `include "sequences/SBINIT/sbi6_out_of_reset_vseq.svh"
  `include "sequences/SBINIT/sbi7_done_exchange_vseq.svh"

  // Ingress sequences.
  `include "sequences/Ingress/ing_01_vseq.svh"
  `include "sequences/Ingress/ing_02_vseq.svh"
  `include "sequences/Ingress/ing_03_vseq.svh"
  `include "sequences/Ingress/ing_04_vseq.svh"
  `include "sequences/Ingress/ing_05_vseq.svh"
  `include "sequences/Ingress/ing_06_vseq.svh"
  `include "sequences/Ingress/ing_07_vseq.svh"
  `include "sequences/Ingress/ing_08_vseq.svh"
  `include "sequences/Ingress/ing_09_vseq.svh"
  `include "sequences/Ingress/ing_10_vseq.svh"
  `include "sequences/Ingress/ing_11_vseq.svh"
  `include "sequences/Ingress/ing_14_vseq.svh"
  `include "sequences/Ingress/ing_15_vseq.svh"
  `include "sequences/Ingress/ing_16_vseq.svh"
  `include "sequences/Ingress/ing_17_vseq.svh"
  `include "sequences/Ingress/ing_18_vseq.svh"
  `include "sequences/Ingress/ing_19_vseq.svh"
  `include "sequences/Ingress/ing_20_vseq.svh"
  `include "sequences/Ingress/ing_21_vseq.svh"
  `include "sequences/Ingress/ing_clk_vseq.svh"

  // Egress sequences.
  `include "sequences/Egress/egr_01_vseq.svh"

  `include "coverage/ie_cover.svh"

  // IngressEgress sequences.
  `include "sequences/IngressEgress/ie_base_vseq.svh"
  `include "sequences/IngressEgress/ie_01_vseq.svh"
  `include "sequences/IngressEgress/ie_02_vseq.svh"
  `include "sequences/IngressEgress/ie_03_vseq.svh"
  `include "sequences/IngressEgress/ie_04_vseq.svh"

  // `include "sb_predictor.svh"
  // `include "sb_comparator.svh"
  // `include "tb_scoreboard.svh"

  `include "scoreboards/Ingress/ing_predictor.svh"
  `include "scoreboards/Ingress/ing_comparator.svh"
  `include "scoreboards/Ingress/ing_scoreboard.svh"

  `include "scoreboards/Egress/egr_predictor.svh"
  `include "scoreboards/Egress/egr_comparator.svh"
  `include "scoreboards/Egress/egr_scoreboard.svh"

  `include "coverage/ing_cover.svh"
  `include "coverage/ing_clk_cover.svh"
  `include "coverage/sbinit_cover.svh"
  `include "env.svh"

  //`include "tr_sequence.svh"

  `include "tests/test_base.svh"
  `include "tests/test1.svh"
  `include "tests/test_sbinit.svh"
  `include "tests/test_ing.svh"
  `include "tests/test_ing_clk.svh"
  `include "tests/test_sbinit_msg.svh"
  `include "tests/test_ie.svh"
  //`include "sb_calc_exp.svh"
endpackage                        

`endif
