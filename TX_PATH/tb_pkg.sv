`ifndef TB_PKG__SV
`define TB_PKG__SV 

`include "CYCLE.sv"
`include "uvm_macros.svh"

package tb_pkg;
  import uvm_pkg::*;
  import ltsm_shared_pkg::*;
  // 1. LTSM Agent (must come before LTSM Sequences & env)
  `include "LTSM Agent/ltsm_seq_item.svh"
  `include "LTSM Agent/ltsm_sequence.svh"
  `include "LTSM Agent/ltsm_driver.svh"
  `include "LTSM Agent/ltsm_monitor.svh"
  `include "LTSM Agent/ltsm_sequencer.svh"
  `include "LTSM Agent/ltsm_agent.svh"

  // LTSM sequences
  `include "LTSM Agent/sequences/ltsm_base_seq.svh"
  `include "LTSM Agent/sequences/ltsm_active_seq.svh"
  `include "LTSM Agent/sequences/ltsm_l1_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_linkspeed_to_linkinit_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_linkspeed_to_phyretrain_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_linkspeed_to_repair_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_linkspeed_to_speedidle_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_repair_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_speedidle_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq.svh"
  `include "LTSM Agent/sequences/ltsm_mbtrain_valvref_datavref_seq.svh"
  `include "LTSM Agent/sequences/ltsm_phyretrain_seq.svh"
  `include "LTSM Agent/sequences/ltsm_reset_seq.svh"
  `include "LTSM Agent/sequences/ltsm_sbinit_to_mbinit_seq.svh"
  `include "LTSM Agent/sequences/ltsm_trainerror_seq.svh"

  // 2. Link Agent (seq_item -> monitor -> agent)
  `include "Link Agent/link_seq_item.svh"
  `include "Link Agent/link_monitor.svh"
  `include "Link Agent/link_agent.svh"

  // 3. RDI Agent (seq_item -> driver/sequencer/monitor -> agent -> sequence)
  `include "RDI Agent/rdi_seq_item.svh"
  `include "RDI Agent/rdi_driver.svh"
  `include "RDI Agent/rdi_sequencer.svh"
  `include "RDI Agent/rdi_monitor.svh"
  `include "RDI Agent/rdi_agent.svh"

  // RDI sequences
  `include "RDI Agent/Sequences/rdi_base_seq.svh"
  `include "RDI Agent/Sequences/rdi_back2back_seq.svh"
  `include "RDI Agent/Sequences/rdi_handshake_seq.svh"
  `include "RDI Agent/Sequences/rdi_illegal_map_seq.svh"
  `include "RDI Agent/Sequences/rdi_non_active_seq.svh"
  `include "RDI Agent/Sequences/rdi_single_flit_seq.svh"
  `include "RDI Agent/Sequences/rdi_timing_variants_seq.svh"

  // 4. Sequencer Pool & Virtual Sequences (sqr_pool must precede env & test_base)
  `include "Virtual_Sequences/sqr_pool.svh"
  `include "Virtual_Sequences/vseq_base.svh"
  `include "Virtual_Sequences/vseq1.svh"
  `include "Virtual_Sequences/vseq2.svh"
  `include "Virtual_Sequences/vseq3.svh"
  `include "Virtual_Sequences/vseq4.svh"
  `include "Virtual_Sequences/vseq5.svh"
  `include "Virtual_Sequences/vseq6.svh"
  `include "Virtual_Sequences/vseq7.svh"
  `include "Virtual_Sequences/vseq8.svh"
  `include "Virtual_Sequences/vseq9.svh"

  // 5. Coverage & Scoreboard (predictor/comparator before scoreboard)
  `include "Coverage/tx_coverage_collector.svh"
  `include "Scoreboard/active_flit_pkt.svh"
  `include "Scoreboard/sb_predictor.svh"
  `include "Scoreboard/sb_calc_rdi_exp.svh"
  `include "Scoreboard/sb_calc_exp.svh"
  `include "Scoreboard/sb_comparator.svh"
  `include "Scoreboard/sb_cmp_active.svh"
  `include "Scoreboard/tb_scoreboard.svh"


  // 6. Environment & Tests
  `include "env.svh"
  `include "Tests/test_base.svh"
  `include "Tests/test1.svh"
  `include "Tests/active_traffic_test.svh"
  `include "Tests/sending_flit_non_active_test.svh"
  `include "Tests/illegal_maps_active_test.svh"

endpackage

`endif
