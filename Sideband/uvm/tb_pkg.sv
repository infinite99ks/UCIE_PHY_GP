`ifndef TB_PKG__SV
`define TB_PKG__SV

`include "CYCLE.sv"

`include "uvm_macros.svh"

// Our BFMs
`include "../bfms/ltsm_bfm.sv"
`include "../bfms/phylink_bfm.sv"
`include "../bfms/rx_bfm.sv"
`include "../bfms/tx_bfm.sv"

package tb_pkg;
  import uvm_pkg::*;

  typedef enum {packet, raw} kind_e; // For phylink agent.

  // Our added files.
  `include "sb_virtual_sequencer.svh"
  `include "sequences/sb_base_vseq.svh"

  // Boilerplate template files.
  `include "seq_item_temp.svh"
  `include "tb_cover.svh"

  // LTSM Agent.
  `include "agents/ltsm_agt/tb_driver.svh"
  `include "agents/ltsm_agt/tb_sequencer.svh"
  `include "agents/ltsm_agt/tb_monitor.svh"
  `include "agents/ltsm_agt/tb_agent.svh"

  // PHY Link Agent.
  `include "agents/phylink_agt/tb_driver.svh"
  `include "agents/phylink_agt/tb_sequencer.svh"
  `include "agents/phylink_agt/tb_monitor.svh"
  `include "agents/phylink_agt/tb_agent.svh"

  // RX Agent.
  `include "agents/rx_agt/tb_driver.svh"
  `include "agents/rx_agt/tb_sequencer.svh"
  `include "agents/rx_agt/tb_monitor.svh"
  `include "agents/rx_agt/tb_agent.svh"

  // TX Agent.
  `include "agents/tx_agt/tb_driver.svh"
  `include "agents/tx_agt/tb_sequencer.svh"
  `include "agents/tx_agt/tb_monitor.svh"
  `include "agents/tx_agt/tb_agent.svh"

  `include "sb_predictor.svh"
  `include "sb_comparator.svh"
  `include "tb_scoreboard.svh"
  `include "env.svh"

  `include "tr_sequence.svh"

  `include "test_base.svh"
  `include "test1.svh"
  `include "sb_calc_exp.svh"
endpackage                        

`endif
