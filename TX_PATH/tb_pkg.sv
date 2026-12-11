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
    `include "LTSM Agent/NEW SEQUENCES/ltsm_base_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_reset_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_trainerror_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_sbinit_to_mbinit_repairval_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_phyretrain_to_speedidle_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_valvref_datavref_speedidle_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_linkspeed_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_linkspeed_to_linkinit_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_repair_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbtrain_active_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_repairmb_0_3_degApplied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_repairmb_0_7degApplied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_repairmb_4_7_degApplied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_repairmb_8_15_degApplied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_reversal_applied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_mbinit_reversal_notApplied_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_phyretrain_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_l1_to_Speedidle_seq.svh"
    `include "LTSM Agent/NEW SEQUENCES/ltsm_l1_to_trainerror_seq.svh"
    // ltsm_linkspeed_phyretrain_seq.svh is intentionally empty.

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
    `include "RDI Agent/rdi_sequence.svh"

    // 4. Sequencer Pool & Virtual Sequences (sqr_pool must precede env & test_base)
    `include "Virtual_Sequences/sqr_pool.svh"
    `include "Virtual_Sequences/vseq_base.svh"
    `include "Virtual_Sequences/vseq1.svh"

    // 5. Coverage & Scoreboard (predictor/comparator before scoreboard)
    `include "tx_coverage_collector.svh"
    `include "Scoreboard/sb_predictor.svh"
    `include "Scoreboard/sb_calc_exp.svh"
    `include "Scoreboard/sb_comparator.svh"
    `include "Scoreboard/tb_scoreboard.svh"

    // 6. Environment & Tests
    `include "env.svh"
    `include "Tests/test_base.svh"
    `include "Tests/test1.svh"

endpackage

`endif