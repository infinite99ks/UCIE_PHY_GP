import uvm_pkg::*;
import ltsm_shared_pkg::*;
`include "uvm_macros.svh"

`uvm_analysis_imp_decl(_ltsm)
`uvm_analysis_imp_decl(_tx_link)
`uvm_analysis_imp_decl(_rdi)

class tx_coverage_collector extends uvm_component;
    `uvm_component_utils(tx_coverage_collector)
    
    uvm_analysis_imp_ltsm    #(ltsm_seq_item,    tx_coverage_collector) imp_ltsm;
    uvm_analysis_imp_tx_link #(link_seq_item, tx_coverage_collector) imp_tx_link;
    uvm_analysis_imp_rdi #(rdi_seq_item, tx_coverage_collector) imp_rdi;

    ltsm_encodings_e     state_encodings;
    ltsm_map_encodings_e map_encodings;
    half_rate_enable_e   half_rate_e;
    logic                m_tx_done;

    // each lane over an entire i_clk_l 
    typedef enum logic [1:0] {
        LANE_ALL_LOW       = 2'd0, 
        LANE_ALL_Z         = 2'd1, 
        LANE_ACTIVE_OR_ERR = 2'd2  // Toggling, high, or unexpected value
    } lane_status_e;

    typedef struct {
        ltsm_encodings_e     enc;
        ltsm_encodings_e     parent_state;
        ltsm_map_encodings_e applied_map;
        half_rate_enable_e   halfrate;
    } ltsm_lane_ctx_t;

    
    ltsm_encodings_e     m_parent_state_q = ENC_RESET;
    ltsm_map_encodings_e m_applied_map_q  = DEGRADE_TO_0_15_LANES;
    ltsm_lane_ctx_t      ltsm_ctx_q[$];
    link_seq_item        link_pkt_q[$];

    // Sampled variables for tx_lanes_cvg (1 sample per settled i_clk_l link window)
    ltsm_encodings_e lane_state;
    ltsm_encodings_e lane_parent_state;
    lane_status_e    clk_p_status;
    lane_status_e    clk_n_status;
    lane_status_e    track_status;
    lane_status_e    valid_status;
    lane_status_e    data_status;

    // Readiness flags for cross coverage across separate monitors
    bit m_ltsm_seen;
    bit m_tx_link_seen;
    bit m_rdi_seen;

    // Timestamps so RDI x LTSM cross samples once per i_clk_l edge after both monitors update
    time m_ltsm_time;
    time m_rdi_time;

    // Signals from RDI agent (scalar snapshots; avoids storing 2048-bit i_lp_data)
    logic                        rdi_reset;
    logic                        rdi_lp_irdy;
    logic                        rdi_lp_valid;
    logic                        rdi_pl_trdy;
    logic [2:0]                  rdi_lane_map_code;
    rdi_seq_item::flit_pattern_e data_pat;

    // TX-IO-05: Counters and sampled delays for RDI handshake timing variants
    int irdy_only_cnt  = 0; // cycles i_lp_irdy=1 while i_lp_valid=0
    int valid_only_cnt = 0; // cycles i_lp_valid=1 while i_lp_irdy=0
    int valid_wait_cnt = 0; // backpressure cycles: i_lp_valid=1 while o_pl_trdy=0
    int irdy_to_valid_delay; // >0: irdy led, 0: same cycle, <0: valid led
    int valid_to_trdy_delay; // >=0: stall cycles waited for o_pl_trdy=1

    // TX-IO-14: Idle gap length before burst start
    int idle_cnt     = 0; // consecutive idle cycles (i_lp_irdy=0 && i_lp_valid=0)
    int pre_idle_len = 0; // idle cycles immediately preceding an accepted flit

    // TX-IO-04: Zero-bubble consecutive back-to-back accepted flits
    int         consec_flit_cnt = 0;      // consecutive accepted flits without dropping irdy/valid
    logic [2:0] prev_lane_map   = 3'b000; // lane map code of previous flit in burst

    covergroup ltsm_cvg;
        option.per_instance = 1;
        option.auto_bin_max = 0;
        cp_states: coverpoint state_encodings {
            bins required_states[] = {
                ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
                ENC_MBINIT_REPAIRCLK, ENC_MBINIT_REPAIRCLK_PAT_GEN,
                ENC_MBINIT_REPAIRVAL, ENC_MBINIT_REPAIRVAL_PAT_GEN,
                ENC_MBINIT_REVERSAL, ENC_MBINIT_REVERSAL_PER_LANE, ENC_MBINIT_REVERSAL_APPLY,
                ENC_MBINIT_REPAIRMB, ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,
                ENC_MBTRAIN_VALVREF, ENC_MBTRAIN_DATAVREF,
                ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL,
                ENC_MBTRAIN_VALTRAINVREF, ENC_MBTRAIN_RXDESKEW, ENC_MBTRAIN_DTC2,
                ENC_MBTRAIN_LINKSPEED, ENC_MBTRAIN_REPAIR, ENC_MBTRAIN_REPAIR_APPLY_DEGRADE,
                ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_TXSELFCAL,
                ENC_PHYRETRAIN, ENC_TRAINERROR,
                ENC_MBTRAIN_VALTRAINCENTER, ENC_MBTRAIN_DATATRAINVREF,
                ENC_LINKINIT, ENC_ACTIVE, ENC_L1,
                ENC_TX_EYE_LFSR_CLEAR, ENC_TX_EYE_PAT_GEN,
                ENC_RX_EYE_LFSR_CLEAR, ENC_RX_EYE_PAT_GEN
            };
            bins others[] = default;
        }

        // State Transitions
        cp_transitions: coverpoint state_encodings {

            bins eye_tx_start_pattern                  = (ENC_D2C_TX_INIT_HND=>ENC_TX_EYE_LFSR_CLEAR=>ENC_TX_EYE_PAT_GEN);
            bins eye_tx_complete_pattern               = (ENC_TX_EYE_PAT_GEN=>ENC_D2C_TX_RESULT_HND=>ENC_D2C_TX_END_INIT_HND);
            bins eye_rx_start_pattern                  = (ENC_D2C_RX_INIT_HND=>ENC_RX_EYE_LFSR_CLEAR=>ENC_RX_EYE_PAT_GEN );
            bins eye_rx_complete_pattern               = (ENC_RX_EYE_PAT_GEN =>ENC_D2C_RX_RESULT_HND=>ENC_D2C_RX_SWEEP_RESULT_HND=>ENC_D2C_RX_END_INIT_HND);
            bins sbinit_mbinit_transition              = (ENC_RESET=> ENC_SBINIT=> ENC_SBINIT_OUT_OF_RESET=>ENC_SBINIT_DONE_HND=>ENC_MBINIT_PARAM=> ENC_MBINIT_CAL);

            // ---MBINIT.REPAIRCLK (TX-PATH04)
            bins mbinit_repairclk_to_pattern_trans     = (ENC_MBINIT_REPAIRCLK => ENC_MBINIT_REPAIRCLK_PAT_GEN);
            bins mbinit_repairclk_pattern_to_end_trans = (ENC_MBINIT_REPAIRCLK_PAT_GEN=>ENC_REPAIRCLK_RESULT_HND=>ENC_REPAIRCLK_DONE_HND);

            // ---MBINIT.REPAIRVAL (TX-PATH07)
            bins mbinit_repairval_to_pattern_trans     = (ENC_MBINIT_REPAIRVAL => ENC_MBINIT_REPAIRVAL_PAT_GEN);
            bins mbinit_repairval_pattern_to_end_trans = (ENC_MBINIT_REPAIRVAL_PAT_GEN=>ENC_REPAIRVAL_RESULT_HND=>ENC_REPAIRVAL_DONE_HND);

            // ---MBINIT.REVERSALMB (TX-PATH11, TX-PATH12)
            bins mbinit_reversal_pat_to_apply_trans    = (ENC_MBINIT_REVERSAL_PER_LANE => ENC_REVERSAL_RESULT_HND=> ENC_MBINIT_REVERSAL_APPLY);
            bins mbinit_reversal_apply_to_pat_trans    = (ENC_MBINIT_REVERSAL_APPLY => ENC_MBINIT_REVERSAL_PER_LANE);
            bins mbinit_reversal_pattern_to_end_trans  = (ENC_MBINIT_REVERSAL_PER_LANE=>ENC_REVERSAL_RESULT_HND=>ENC_REVERSAL_DONE_HND);

            // ---MBINIT.REPAIRMB (TX-PATH15 .. TX-PATH22)
            bins mbinit_repairmb_to_pat_trans          = (ENC_MBINIT_REPAIRMB =>ENC_D2C_TX_INIT_HND=> ENC_TX_EYE_LFSR_CLEAR=> ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_pat_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_D2C_TX_INIT_HND=> ENC_TX_EYE_LFSR_CLEAR=>ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_err_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_TRAINERROR=>ENC_TRAINERROR_WAIT);

            // ---MBTRAIN.VALVREF (TX-PATH24)
            bins mbtrain_valvref_to_rx_pat_trans       = (ENC_MBTRAIN_VALVREF => ENC_D2C_RX_INIT_HND=> ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.DATAVREF (TX-PATH26, TX-PATH27)
            bins mbtrain_datavref_to_rx_pat_trans      = (ENC_MBTRAIN_DATAVREF => ENC_D2C_RX_INIT_HND=> ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.SPEEDIDLE entries (TX-PATH29)
            bins datavref_to_speedidle_trans           = (ENC_DATAVREF_END_HND => ENC_MBTRAIN_SPEEDIDLE => ENC_SPEEDIDLE_END_HND);
            bins l1_to_speedidle_trans                 = (ENC_L1 => ENC_L1_STATE=>ENC_EXIT_HS_HND=> ENC_MBTRAIN_SPEEDIDLE=>ENC_SPEEDIDLE_END_HND);
            bins linkspeed_to_speedidle_trans          = (ENC_MBTRAIN_LINKSPEED => ENC_LINKSPEED_ERROR_REQ => ENC_LINKSPEED_EXIT_SPEED_DEGRADE => ENC_MBTRAIN_SPEEDIDLE => ENC_SPEEDIDLE_END_HND);
    
            // ---MBTRAIN.VALTRAINCENTER (TX-PATH32)
            bins valtraincenter_to_tx_pat_seq_trans    = (ENC_MBTRAIN_VALTRAINCENTER => ENC_D2C_TX_INIT_HND => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            //bins valtraincenter_to_tx_pat_direct_trans = (ENC_MBTRAIN_VALTRAINCENTER => ENC_TX_EYE_PAT_GEN);

            // ---MBTRAIN.VALTRAINVREF (TX-PATH33)
            bins valtrainvref_to_rx_pat_seq_trans      = (ENC_MBTRAIN_VALTRAINVREF => ENC_D2C_RX_INIT_HND => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);
            //bins valtrainvref_to_rx_pat_direct_trans   = (ENC_MBTRAIN_VALTRAINVREF => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.DATATRAINCENTER1 / DATATRAINVREF / DATATRAINCENTER2 (TX-PATH35)
            bins dtc1_to_tx_pat_trans                  = (ENC_MBTRAIN_DTC1 => ENC_D2C_TX_INIT_HND => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins dtc2_to_tx_pat_trans                  = (ENC_MBTRAIN_DTC2 => ENC_D2C_TX_INIT_HND => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins datatrainvref_to_rx_pat_trans         = (ENC_MBTRAIN_DATATRAINVREF => ENC_D2C_RX_INIT_HND => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.RXDESKEW (TX-PATH36)
            bins rxdeskew_to_rx_pat_trans              = (ENC_MBTRAIN_RXDESKEW => ENC_RXDESKEW_EQ_PRESET_HND=>ENC_RXDESKEW_DESKEW_OP=>ENC_D2C_RX_INIT_HND=>ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);
            bins rxdeskew_to_d2c1                      = (ENC_RXDESKEW_DATACENTER_HND=>ENC_MBTRAIN_DTC1);
            bins rxdeskwe_to_d2c2                      = (ENC_RXDESKEW_END_HND=>ENC_MBTRAIN_DTC2);
            // ---MBTRAIN.LINKSPEED (TX-PATH38)
            bins linkspeed_to_tx_pat_trans             = (ENC_MBTRAIN_LINKSPEED =>  ENC_D2C_TX_INIT_HND=>ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins linkspeed_to_linkinit                = (ENC_LINKSPEED_DONE_HND =>ENC_LINKINIT=>ENC_LINKINIT_LP_WAKE_REQ_HND =>ENC_LINKINIT_STATE_REQ_HND);
            bins linkspeed_to_pyretrain                = (ENC_LINKSPEED_ERROR_REQ=>ENC_LINKSPEED_PHY_RETRAIN_HND=>ENC_PHYRETRAIN);
            bins linkspeed_to_mbtrain_repair           = (ENC_LINKSPEED_ERROR_REQ=>ENC_LINKSPEED_EXIT_REPAIR_HND=>ENC_MBTRAIN_REPAIR);
            bins linkspeed_to_speedidel                = (ENC_LINKSPEED_ERROR_REQ=>ENC_LINKSPEED_EXIT_SPEED_DEGRADE=>ENC_MBTRAIN_SPEEDIDLE);
        
            // ---MBTRAIN.REPAIR (TX-PATH39)
            bins mbtrain_repair_to_apply_trans         = (ENC_MBTRAIN_REPAIR => ENC_MBTRAIN_REPAIR_APPLY_DEGRADE=>ENC_REPAIR_END_HND);
            bins mbtrain_repair_to_txselfcal           = (ENC_REPAIR_END_HND=>ENC_MBTRAIN_TXSELFCAL);
            // ---LINKINIT to ACTIVE---
            bins linkinit_to_active                    = (ENC_LINKINIT=>ENC_LINKINIT_LP_WAKE_REQ_HND=>ENC_LINKINIT_STATE_REQ_HND=>ENC_ACTIVE);
            // ---PHYRETRAIN from ACTIVE (TX-PATH40)
            bins active_to_phyretrain_trans            = (ENC_ACTIVE => ENC_PHYRETRAIN=> ENC_PHYRETRAIN_RETRAIN_HND=>ENC_PHYRETRAIN_START_REQ_HND );
            // ---PHYRETRAIN Exit Transitions
            bins phyretrain_to_txselfcal_trans         = (ENC_PHYRETRAIN_START_REQ_HND => ENC_MBTRAIN_TXSELFCAL);
            bins phyretrain_to_speedidle_trans         = (ENC_PHYRETRAIN_START_REQ_HND => ENC_MBTRAIN_SPEEDIDLE);
            bins phyretrain_to_repair_trans            = (ENC_PHYRETRAIN_START_REQ_HND => ENC_MBTRAIN_REPAIR);

            // Any state to TRAINERROR
            bins to_trainerror = (
                ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
                ENC_MBINIT_REPAIRCLK, ENC_MBINIT_REPAIRCLK_PAT_GEN,
                ENC_MBINIT_REPAIRVAL, ENC_MBINIT_REPAIRVAL_PAT_GEN,
                ENC_MBINIT_REVERSAL, ENC_MBINIT_REVERSAL_PER_LANE, ENC_MBINIT_REVERSAL_APPLY,
                ENC_MBINIT_REPAIRMB, ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,
                ENC_MBTRAIN_VALVREF, ENC_MBTRAIN_DATAVREF,
                ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL,
                ENC_MBTRAIN_VALTRAINVREF, ENC_MBTRAIN_RXDESKEW, ENC_MBTRAIN_DTC2,
                ENC_MBTRAIN_LINKSPEED, ENC_MBTRAIN_REPAIR, ENC_MBTRAIN_REPAIR_APPLY_DEGRADE,
                ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_TXSELFCAL,
                ENC_PHYRETRAIN,ENC_PHYRETRAIN_START_REQ_HND,ENC_MBTRAIN_VALTRAINCENTER, ENC_MBTRAIN_DATATRAINVREF,
                ENC_LINKINIT, ENC_ACTIVE, ENC_L1,
                ENC_TX_EYE_LFSR_CLEAR, ENC_TX_EYE_PAT_GEN,
                ENC_RX_EYE_LFSR_CLEAR, ENC_RX_EYE_PAT_GEN,ENC_RXDESKEW_TRAIN_ERROR_HND
                => ENC_TRAINERROR
            );
        }

        // Lane Map, Halfrate & Completion Flag
        cp_map_e: coverpoint map_encodings {
            bins degrade_not_possible = { DEGRADE_NOT_POSSIBLE };
            bins degrade_0_7          = { DEGRADE_TO_0_7_LANES };
            bins degrade_8_15         = { DEGRADE_TO_8_15_LANES };
            bins degrade_0_3          = { DEGRADE_TO_0_3_LANES };
            bins degrade_4_7          = { DEGRADE_TO_4_7_LANES };
            bins full_width           = { DEGRADE_TO_0_15_LANES };
            //bins other                = {DEGRADE_NOT_POSSIBLE,DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES,DEGRADE_TO_0_3_LANES,DEGRADE_TO_4_7_LANES,DEGRADE_TO_0_15_LANES}; 
        }

        cp_halfrate: coverpoint half_rate_e {
            bins differential_clock = { DIFFERENTAIL_CLOCK };
            bins quadrature_clock   = { QUADRATURE_CLOCK };
        }

        cp_tx_done: coverpoint m_tx_done {
            bins not_done   = { 1'b0 };
            bins done       = { 1'b1 };
            bins transition = (1'b0 => 1'b1);
        }

        // Cross Coverage by State
        //------ MBINIT.REPAIRCLK (TX-PATH04, TX-PATH05) ------
        cross_mbinit_repairclk: cross cp_states, cp_halfrate, cp_tx_done {
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} && binsof(cp_halfrate.differential_clock)&& binsof(cp_tx_done.transition);
            ignore_bins non_repairclk = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN};
        }

        //------ MBINIT.REPAIRVAL (TX-PATH07, TX-PATH08) ------
        cross_mbinit_repairval: cross cp_states, cp_halfrate, cp_tx_done {
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN} && binsof(cp_halfrate.differential_clock) && binsof(cp_tx_done.transition);
            ignore_bins non_repairval = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN};
        }

        //------ MBINIT.REVERSALMB (TX-PATH10, TX-PATH12, TX-PATH13) ------
        cross_mbinit_reversal: cross cp_states, cp_halfrate, cp_tx_done {
            bins per_lane_id_done = binsof(cp_states.required_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE} && binsof(cp_halfrate.differential_clock) && binsof(cp_tx_done.transition);
            ignore_bins non_reversal = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE};
        }
        //------ MBINIT.REPAIRMB (TX-PATH15 .. TX-PATH22) ------
        cross_mbinit_repairmb_apply: cross cp_states, cp_map_e {
            bins apply_degrade_maps = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE} && (binsof(cp_map_e.degrade_0_7) || binsof(cp_map_e.degrade_8_15) || binsof(cp_map_e.degrade_4_7)  ||binsof(cp_map_e.degrade_0_3));
            bins degradation_not_pos= binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE} && binsof(cp_map_e.degrade_not_possible);
            bins deg_not_required   = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE} && binsof(cp_map_e.full_width);
            ignore_bins non_apply   = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE};
        }

        cross_mbinit_repairmb_pat: cross cp_states, cp_map_e, cp_halfrate, cp_tx_done {
            //option.cross_auto_bin_max = 0;
            bins post_degrade_pat_done = binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN} && binsof(cp_halfrate.differential_clock)
                                         && binsof(cp_tx_done.transition) && (binsof(cp_map_e.degrade_0_7) || binsof(cp_map_e.degrade_8_15));
            ignore_bins non_repairmb_pat =!binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN} || binsof(cp_tx_done.not_done) || binsof(cp_map_e.degrade_not_possible);
        }

        //------ MBTRAIN.VALVREF (TX-PATH24)/ MBTRAIN.DATAVREF (TX-PATH27)/MBTRAIN.VALTRAINVREF (TX-PATH33)/DATATRAINVREF ------
        cross_mbtrain_valvref_datavref: cross cp_states, cp_tx_done {
            bins valvref_pat_done   = binsof(cp_states.required_states) intersect {ENC_RX_EYE_PAT_GEN}&& binsof(cp_tx_done.transition);
            ignore_bins non_valvref = !binsof(cp_states.required_states) intersect {ENC_RX_EYE_PAT_GEN};
        }
        //------ MBTRAIN.VALTRAINCENTER (TX-PATH32)/MBTRAIN.DATATRAINCENTER1 /MBTRAIN.DATATRAINCENTER2 /MBTRAIN.LINKSPEED (TX-PATH38)------
        cross_mbtrain_valtraincenter: cross cp_states, cp_tx_done {
            bins valtraincenter_pat_done   = binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN}&& binsof(cp_tx_done.transition);
            ignore_bins non_valtraincenter = !binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN};
        }
       
        //------ MBTRAIN.REPAIR (TX-PATH39) ------
        cross_mbtrain_repair: cross cp_states, cp_map_e {
            bins repair_apply_maps = binsof(cp_states.required_states) intersect {ENC_MBTRAIN_REPAIR_APPLY_DEGRADE} && (binsof(cp_map_e.degrade_0_7) || binsof(cp_map_e.degrade_8_15));
            ignore_bins non_repair = !binsof(cp_states.required_states) intersect {ENC_MBTRAIN_REPAIR_APPLY_DEGRADE};
            ignore_bins not_avail_deg = binsof(cp_map_e.degrade_0_3) || binsof(cp_map_e.degrade_4_7)|| binsof(cp_map_e.degrade_not_possible);
        }

        //------ PHYRETRAIN Repair Exit x Lane Map ------
        cross_phyretrain_repair_map: cross cp_transitions, cp_map_e {
            bins repair_maps = binsof(cp_transitions.phyretrain_to_repair_trans) && (binsof(cp_map_e.degrade_0_7) || binsof(cp_map_e.degrade_8_15) );
            ignore_bins not_avail_deg = binsof(cp_map_e.degrade_not_possible)|| binsof(cp_map_e.degrade_4_7)||binsof(cp_map_e.degrade_0_3)||binsof(cp_map_e.full_width);
            ignore_bins non_repair_exit = !binsof(cp_transitions.phyretrain_to_repair_trans);
        }
    endgroup

    covergroup tx_lanes_cvg;
        option.per_instance = 1;
        option.auto_bin_max = 0;

        cp_lane_state: coverpoint lane_state {
            bins held_low_states[] = { ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_REPAIR, ENC_LINKINIT, ENC_PHYRETRAIN };
            bins tri_states[]      = { ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL, ENC_MBTRAIN_TXSELFCAL, ENC_L1, ENC_TRAINERROR };
            bins action_states[]   = { ENC_MBINIT_REPAIRCLK_PAT_GEN, ENC_MBINIT_REPAIRVAL_PAT_GEN, ENC_MBINIT_REVERSAL_PER_LANE, ENC_TX_EYE_PAT_GEN, ENC_RX_EYE_PAT_GEN, ENC_RXCLKCAL_CLK_SHIFT_OP };
            bins others[]          = default;
        }

        cp_parent_state: coverpoint lane_parent_state {
            bins reversal_parent       = { ENC_MBINIT_REVERSAL };
            bins repairmb_parent       = { ENC_MBINIT_REPAIRMB };
            bins rx_val_eye_parents[]  = { ENC_MBTRAIN_VALVREF, ENC_MBTRAIN_VALTRAINVREF };
            bins rx_data_eye_parents[] = { ENC_MBTRAIN_DATAVREF, ENC_MBTRAIN_DATATRAINVREF, ENC_MBTRAIN_RXDESKEW };
            bins tx_val_eye_parent     = { ENC_MBTRAIN_VALTRAINCENTER };
            bins tx_data_eye_parents[] = { ENC_MBTRAIN_DTC1, ENC_MBTRAIN_DTC2, ENC_MBTRAIN_LINKSPEED };
            bins other_parents         = default;
        }

        cp_clkp_lane: coverpoint clk_p_status {
            bins low           = { LANE_ALL_LOW };
            bins tri_state     = { LANE_ALL_Z };
            bins active_or_err = { LANE_ACTIVE_OR_ERR };
        }
        cp_clkn_lane: coverpoint clk_n_status {
            bins low           = { LANE_ALL_LOW };
            bins tri_state     = { LANE_ALL_Z };
            bins active_or_err = { LANE_ACTIVE_OR_ERR };
        }
        cp_track_lane: coverpoint track_status {
            bins low           = { LANE_ALL_LOW };
            bins tri_state     = { LANE_ALL_Z };
            bins active_or_err = { LANE_ACTIVE_OR_ERR };
        }
        cp_valid_lane: coverpoint valid_status {
            bins low           = { LANE_ALL_LOW };
            bins tri_state     = { LANE_ALL_Z };
            bins active_or_err = { LANE_ACTIVE_OR_ERR };
        }
        cp_data_lanes: coverpoint data_status {
            bins low           = { LANE_ALL_LOW };
            bins tri_state     = { LANE_ALL_Z };
            bins active_or_err = { LANE_ACTIVE_OR_ERR };
        }

        // All lanes tri-stated in RESET/SBINIT/PARAM/CAL/TXSELFCAL/L1/TRAINERROR
        cp_lane_zz: cross cp_lane_state, cp_clkp_lane, cp_clkn_lane, cp_track_lane, cp_valid_lane, cp_data_lanes {
            bins all_zz                = binsof(cp_lane_state.tri_states) && binsof(cp_clkp_lane.tri_state) && binsof(cp_clkn_lane.tri_state) && binsof(cp_track_lane.tri_state) && binsof(cp_valid_lane.tri_state) && binsof(cp_data_lanes.tri_state);
            ignore_bins not_zz         = !binsof(cp_lane_state.tri_states);
            illegal_bins invalid_clk_p = binsof(cp_lane_state.tri_states) && !binsof(cp_clkp_lane.tri_state);
            illegal_bins invalid_clk_n = binsof(cp_lane_state.tri_states) && !binsof(cp_clkn_lane.tri_state);
            illegal_bins invalid_track = binsof(cp_lane_state.tri_states) && !binsof(cp_track_lane.tri_state);
            illegal_bins invalid_valid = binsof(cp_lane_state.tri_states) && !binsof(cp_valid_lane.tri_state);
            illegal_bins invalid_data  = binsof(cp_lane_state.tri_states) && !binsof(cp_data_lanes.tri_state);
        }

        // All active lanes held low in SPEEDIDLE/REPAIR/LINKINIT/PHYRETRAIN (catches QR o_valid bug!)
        cp_lane_low: cross cp_lane_state, cp_clkp_lane, cp_clkn_lane, cp_track_lane, cp_valid_lane, cp_data_lanes {
            bins all_low               = binsof(cp_lane_state.held_low_states) && binsof(cp_clkp_lane.low) && binsof(cp_clkn_lane.low) && binsof(cp_track_lane.low) && binsof(cp_valid_lane.low) && binsof(cp_data_lanes.low);
            ignore_bins not_low        = !binsof(cp_lane_state.held_low_states);
            illegal_bins invalid_clk_p = binsof(cp_lane_state.held_low_states) && !binsof(cp_clkp_lane.low);
            illegal_bins invalid_clk_n = binsof(cp_lane_state.held_low_states) && !binsof(cp_clkn_lane.low);
            illegal_bins invalid_track = binsof(cp_lane_state.held_low_states) && !binsof(cp_track_lane.low);
            illegal_bins invalid_valid = binsof(cp_lane_state.held_low_states) && !binsof(cp_valid_lane.low);
            illegal_bins invalid_data  = binsof(cp_lane_state.held_low_states) && !binsof(cp_data_lanes.low);
        }

        // MBINIT.REPAIRCLK: valid & data tri-stated
        cp_mbinit_repairclk: cross cp_lane_state, cp_valid_lane, cp_data_lanes {
            bins tri_state_repairclk_data_valid  = binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} && binsof(cp_valid_lane.tri_state) && binsof(cp_data_lanes.tri_state);
            ignore_bins not_repairclk            = !binsof(cp_lane_state) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN};
            illegal_bins invalid_repairclk_valid = binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} && !binsof(cp_valid_lane.tri_state);
            illegal_bins invalid_repairclk_data  = binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} && !binsof(cp_data_lanes.tri_state);
        }

        // MBINIT.REPAIRVAL: data lanes held low
        cp_mbinit_repairval: cross cp_lane_state, cp_data_lanes {
            bins low_repairval_data              = binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN} && binsof(cp_data_lanes.low);
            ignore_bins not_repairval            = !binsof(cp_lane_state) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN};
            illegal_bins invalid_repairval_data  = binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN} && !binsof(cp_data_lanes.low);
        }

        // MBINIT.REVERSAL: track held low 
        cp_mbinit_reversal_repairmb: cross cp_lane_state, cp_parent_state, cp_track_lane {
            bins low_track_reversal             = (binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE} && binsof(cp_parent_state.reversal_parent)) && binsof(cp_track_lane.low);
            ignore_bins not_reversal_repairmb   = !(binsof(cp_lane_state) intersect {ENC_MBINIT_REVERSAL_PER_LANE} && binsof(cp_parent_state.reversal_parent));
            illegal_bins invalid_reversal_track = (binsof(cp_lane_state.action_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE} && binsof(cp_parent_state.reversal_parent)) && !binsof(cp_track_lane.low);
        }
        // MBINIT.REPAIRMB: track held low 
        cp_mbinit_repairmb: cross cp_lane_state, cp_parent_state, cp_track_lane {
            bins low_track_repairmb             = (binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN} && binsof(cp_parent_state.repairmb_parent)) && binsof(cp_track_lane.low);
            ignore_bins not_repairmb            = !(binsof(cp_lane_state) intersect {ENC_TX_EYE_PAT_GEN} && binsof(cp_parent_state.repairmb_parent));
            illegal_bins invalid_repairmb_track = (binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN}&& binsof(cp_parent_state.repairmb_parent))&& !binsof(cp_track_lane.low);
        }

        // MBTRAIN RX eye states (VALVREF/DATAVREF/VALTRAINVREF/DATATRAINVREF/RXDESKEW): track held low
        cp_mbtrain_rx_eye_track_low: cross cp_lane_state, cp_parent_state, cp_track_lane {
            bins low_track_rx_eye              = binsof(cp_lane_state.action_states) intersect {ENC_RX_EYE_PAT_GEN} && (binsof(cp_parent_state.rx_val_eye_parents) || binsof(cp_parent_state.rx_data_eye_parents)) && binsof(cp_track_lane.low);
            ignore_bins not_rx_eye             = !binsof(cp_lane_state) intersect {ENC_RX_EYE_PAT_GEN} || (!binsof(cp_parent_state.rx_val_eye_parents) && !binsof(cp_parent_state.rx_data_eye_parents));
            illegal_bins invalid_rx_eye_track  = binsof(cp_lane_state.action_states) intersect {ENC_RX_EYE_PAT_GEN} && (binsof(cp_parent_state.rx_val_eye_parents) || binsof(cp_parent_state.rx_data_eye_parents)) && !binsof(cp_track_lane.low);
        }

        // MBTRAIN valid-only RX eye states (VALVREF/VALTRAINVREF): active data lanes held low
        cp_mbtrain_rx_val_eye_data_low: cross cp_lane_state, cp_parent_state, cp_data_lanes {
            bins low_data_rx_val_eye             = binsof(cp_lane_state.action_states) intersect {ENC_RX_EYE_PAT_GEN} && binsof(cp_parent_state.rx_val_eye_parents) && binsof(cp_data_lanes.low);
            ignore_bins not_rx_val_eye           = !binsof(cp_lane_state) intersect {ENC_RX_EYE_PAT_GEN} || !binsof(cp_parent_state.rx_val_eye_parents);
            illegal_bins invalid_rx_val_eye_data = binsof(cp_lane_state.action_states) intersect {ENC_RX_EYE_PAT_GEN} && binsof(cp_parent_state.rx_val_eye_parents) && !binsof(cp_data_lanes.low);
        }

        // MBTRAIN.RXCLKCAL: valid & active data lanes held low (catches QR o_valid bug!)
        cp_mbtrain_rxclkcal: cross cp_lane_state, cp_valid_lane, cp_data_lanes {
            bins low_rxclkcal_data_valid        = binsof(cp_lane_state.action_states) intersect {ENC_RXCLKCAL_CLK_SHIFT_OP} && binsof(cp_valid_lane.low) && binsof(cp_data_lanes.low);
            ignore_bins not_rxclkcal            = !binsof(cp_lane_state) intersect {ENC_RXCLKCAL_CLK_SHIFT_OP};
            illegal_bins invalid_rxclkcal_valid = binsof(cp_lane_state.action_states) intersect {ENC_RXCLKCAL_CLK_SHIFT_OP} && !binsof(cp_valid_lane.low);
            illegal_bins invalid_rxclkcal_data  = binsof(cp_lane_state.action_states) intersect {ENC_RXCLKCAL_CLK_SHIFT_OP} && !binsof(cp_data_lanes.low);
        }

        // MBTRAIN TX eye states (VALTRAINCENTER/DTC1/DTC2/LINKSPEED): track held low
        cp_mbtrain_tx_eye_track_low: cross cp_lane_state, cp_parent_state, cp_track_lane {
            bins low_track_tx_eye             = binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN} && (binsof(cp_parent_state.tx_val_eye_parent) || binsof(cp_parent_state.tx_data_eye_parents)) && binsof(cp_track_lane.low);
            ignore_bins not_tx_eye            = !binsof(cp_lane_state) intersect {ENC_TX_EYE_PAT_GEN}
                                             || (!binsof(cp_parent_state.tx_val_eye_parent) && !binsof(cp_parent_state.tx_data_eye_parents));
            illegal_bins invalid_tx_eye_track = binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN} && (binsof(cp_parent_state.tx_val_eye_parent) || binsof(cp_parent_state.tx_data_eye_parents)) && !binsof(cp_track_lane.low);
        }

        // MBTRAIN.VALTRAINCENTER: active data lanes held low
        cp_mbtrain_valtraincenter_data_low: cross cp_lane_state, cp_parent_state, cp_data_lanes {
            bins low_data_valtraincenter             = binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN} && binsof(cp_parent_state.tx_val_eye_parent) && binsof(cp_data_lanes.low);
            ignore_bins not_valtraincenter           = !binsof(cp_lane_state) intersect {ENC_TX_EYE_PAT_GEN}|| !binsof(cp_parent_state.tx_val_eye_parent);
            illegal_bins invalid_valtraincenter_data = binsof(cp_lane_state.action_states) intersect {ENC_TX_EYE_PAT_GEN}&& binsof(cp_parent_state.tx_val_eye_parent) && !binsof(cp_data_lanes.low);
        }
    endgroup

    //==================================================
    // RDI Per-Cycle Coverage (TX-IO-01, 03, 06-12, TX-PATH43, 44, 46)
    // Sampled on every i_clk_l cycle inside write_rdi()
    //==================================================
    covergroup rdi_cvg;
        option.per_instance = 1;
        option.at_least     = 1;

        i_lp_irdy: coverpoint rdi_lp_irdy {
            bins high = {1};
            bins low  = {0};
        }

        i_lp_valid: coverpoint rdi_lp_valid {
            bins high = {1};
            bins low  = {0};
        }

        i_reset: coverpoint rdi_reset {
            bins asserted   = {1};
            bins deasserted = {0};
        }

        o_pl_trdy: coverpoint rdi_pl_trdy {
            bins high = {1};
            bins low  = {0};
        }

        // Classified 2048-bit flit payload pattern
        i_lp_data_pat: coverpoint data_pat {
            bins ones      = {rdi_seq_item::FLIT_ALL_ONES};
            bins zeros     = {rdi_seq_item::FLIT_ALL_ZEROS};
            bins all_A     = {rdi_seq_item::FLIT_ALT_AA};
            bins all_5     = {rdi_seq_item::FLIT_ALT_55};
            bins inc_bytes = {rdi_seq_item::FLIT_INC_BYTES};
            bins random    = {rdi_seq_item::FLIT_RANDOM};
        }

        // Legal width modes (1..5)
        lane_map_code: coverpoint rdi_lane_map_code {
            bins legal[]   = {[1:5]};
        }

        // TX-IO-01 & TX-PATH43 (idle cycles): All 8 combinations of RDI handshake signals
        handshake: cross i_lp_irdy, i_lp_valid, o_pl_trdy;

        // Flit acceptance condition (all 3 handshake signals high)
        accept: coverpoint (rdi_lp_irdy && rdi_lp_valid && rdi_pl_trdy) {
            bins yes = {1};
            bins no  = {0};
        }

        // TX-IO-06..10, TX-IO-12, TX-PATH44 (degraded modes), TX-PATH46 (active bursts): Accepted flit in every legal lane map mode
        legal_accepted: cross lane_map_code, accept {
            bins x16_accepted      = binsof(lane_map_code) intersect {3'b011} && binsof(accept.yes);
            bins x8_lower_accepted = binsof(lane_map_code) intersect {3'b001} && binsof(accept.yes);
            bins x8_upper_accepted = binsof(lane_map_code) intersect {3'b010} && binsof(accept.yes);
            bins x4_lower_accepted = binsof(lane_map_code) intersect {3'b100} && binsof(accept.yes);
            bins x4_upper_accepted = binsof(lane_map_code) intersect {3'b101} && binsof(accept.yes);
            ignore_bins other      = binsof(accept.no);
        }

        // TX-IO-03: Measured o_pl_trdy low duration after an accepted flit (2=x16, 4=x8, 8=x4)
        trdy_low: coverpoint rdi_pl_trdy iff (!rdi_reset) {
            bins low2 = (1 => 0 [*2] => 1);
            bins low4 = (1 => 0 [*4] => 1);
            bins low8 = (1 => 0 [*8] => 1);
        }

        code_x_low: cross lane_map_code, trdy_low {
            bins x16_low2      = binsof(lane_map_code) intersect {3'b011} && binsof(trdy_low.low2);
            bins x8_lower_low4 = binsof(lane_map_code) intersect {3'b001} && binsof(trdy_low.low4);
            bins x8_upper_low4 = binsof(lane_map_code) intersect {3'b010} && binsof(trdy_low.low4);
            bins x4_lower_low8 = binsof(lane_map_code) intersect {3'b100} && binsof(trdy_low.low8);
            bins x4_upper_low8 = binsof(lane_map_code) intersect {3'b101} && binsof(trdy_low.low8);
            ignore_bins other =
                (binsof(lane_map_code) intersect {3'b011}         && !binsof(trdy_low.low2)) ||
                (binsof(lane_map_code) intersect {3'b001, 3'b010} && !binsof(trdy_low.low4)) ||
                (binsof(lane_map_code) intersect {3'b100, 3'b101} && !binsof(trdy_low.low8));
        }

        // TX-IO-11: Incrementing-bytes flit accepted in every legal mode (feeds scoreboard byte/bit-order check)
        inc_bytes_x_map: cross lane_map_code, i_lp_data_pat, accept {
            bins x16_inc      = binsof(lane_map_code) intersect {3'b011} && binsof(i_lp_data_pat.inc_bytes) && binsof(accept.yes);
            bins x8_lower_inc = binsof(lane_map_code) intersect {3'b001} && binsof(i_lp_data_pat.inc_bytes) && binsof(accept.yes);
            bins x8_upper_inc = binsof(lane_map_code) intersect {3'b010} && binsof(i_lp_data_pat.inc_bytes) && binsof(accept.yes);
            bins x4_lower_inc = binsof(lane_map_code) intersect {3'b100} && binsof(i_lp_data_pat.inc_bytes) && binsof(accept.yes);
            bins x4_upper_inc = binsof(lane_map_code) intersect {3'b101} && binsof(i_lp_data_pat.inc_bytes) && binsof(accept.yes);
            ignore_bins other = !binsof(i_lp_data_pat.inc_bytes) || binsof(accept.no);
        }
    endgroup

    //==================================================
    // RDI Per-Accepted-Flit Traffic & Timing Coverage
    // Covers TX-IO-04 (b2b bursts), TX-IO-05 (timing variants), TX-IO-14/16 (pre-burst idle / isolated flit), TX-PATH43 & 46
    // Sampled once per accepted flit (rdi_lp_irdy && rdi_lp_valid && rdi_pl_trdy)
    //==================================================
    covergroup rdi_flit_traffic_cvg;
        option.per_instance = 1;
        option.at_least     = 1;

        // Shared legal lane map coverpoint (used by TX-IO-04 and TX-IO-14)
        cp_lane_map: coverpoint rdi_lane_map_code {
            bins x16      = {3'b011};
            bins x8_lower = {3'b001};
            bins x8_upper = {3'b010};
            bins x4_lower = {3'b100};
            bins x4_upper = {3'b101};
        }

        // --- TX-IO-05: Input handshake lead/lag skew vs. o_pl_trdy stall delay ---
        cp_irdy_to_valid: coverpoint irdy_to_valid_delay {
            bins valid_leads_long  = {[-10:-4]}; // valid asserted 4..10 cycles before irdy
            bins valid_leads_short = {[-3:-1]};  // valid asserted 1..3 cycles before irdy
            bins same_cycle        = {0};        // irdy and valid asserted together
            bins irdy_leads_short  = {[1:3]};    // irdy asserted 1..3 cycles before valid
            bins irdy_leads_long   = {[4:10]};   // irdy asserted 4..10 cycles before valid
        }

        cp_valid_to_trdy: coverpoint valid_to_trdy_delay {
            bins immediate   = {0};     // accepted immediately (o_pl_trdy already high)
            bins short_stall = {[1:3]}; // waited 1..3 cycles for o_pl_trdy
            bins long_stall  = {[4:8]}; // waited 4..8 cycles for o_pl_trdy (x8/x4 backpressure)
        }

        cross_timing: cross cp_irdy_to_valid, cp_valid_to_trdy {
            bins vld_long_imm     = binsof(cp_irdy_to_valid.valid_leads_long)  && binsof(cp_valid_to_trdy.immediate);
            bins vld_long_stall_s = binsof(cp_irdy_to_valid.valid_leads_long)  && binsof(cp_valid_to_trdy.short_stall);
            bins vld_long_stall_l = binsof(cp_irdy_to_valid.valid_leads_long)  && binsof(cp_valid_to_trdy.long_stall);

            bins vld_short_imm     = binsof(cp_irdy_to_valid.valid_leads_short) && binsof(cp_valid_to_trdy.immediate);
            bins vld_short_stall_s = binsof(cp_irdy_to_valid.valid_leads_short) && binsof(cp_valid_to_trdy.short_stall);
            bins vld_short_stall_l = binsof(cp_irdy_to_valid.valid_leads_short) && binsof(cp_valid_to_trdy.long_stall);

            bins same_imm     = binsof(cp_irdy_to_valid.same_cycle) && binsof(cp_valid_to_trdy.immediate);
            bins same_stall_s = binsof(cp_irdy_to_valid.same_cycle) && binsof(cp_valid_to_trdy.short_stall);
            bins same_stall_l = binsof(cp_irdy_to_valid.same_cycle) && binsof(cp_valid_to_trdy.long_stall);

            bins irdy_short_imm     = binsof(cp_irdy_to_valid.irdy_leads_short) && binsof(cp_valid_to_trdy.immediate);
            bins irdy_short_stall_s = binsof(cp_irdy_to_valid.irdy_leads_short) && binsof(cp_valid_to_trdy.short_stall);
            bins irdy_short_stall_l = binsof(cp_irdy_to_valid.irdy_leads_short) && binsof(cp_valid_to_trdy.long_stall);

            bins irdy_long_imm     = binsof(cp_irdy_to_valid.irdy_leads_long) && binsof(cp_valid_to_trdy.immediate);
            bins irdy_long_stall_s = binsof(cp_irdy_to_valid.irdy_leads_long) && binsof(cp_valid_to_trdy.short_stall);
            bins irdy_long_stall_l = binsof(cp_irdy_to_valid.irdy_leads_long) && binsof(cp_valid_to_trdy.long_stall);
        }

        // --- TX-IO-14, TX-IO-16 (isolated flit), TX-PATH43 (ACTIVE idle), TX-PATH46 (idle o_valid=0): Idle gap before burst start x legal lane map ---
        // At 1:64 clock ratio, 9+ i_clk_l cycles >= 576 i_dclk (drains even a 512-UI x4 flit)
        cp_pre_idle: coverpoint pre_idle_len {
            bins short_idle = {[1:8]};
            bins long_idle  = {[9:$]};
        }

        cross_idle_x_map: cross cp_lane_map, cp_pre_idle {
            bins x16_short = binsof(cp_lane_map.x16) && binsof(cp_pre_idle.short_idle);
            bins x16_long  = binsof(cp_lane_map.x16) && binsof(cp_pre_idle.long_idle);

            bins x8_lower_short = binsof(cp_lane_map.x8_lower) && binsof(cp_pre_idle.short_idle);
            bins x8_lower_long  = binsof(cp_lane_map.x8_lower) && binsof(cp_pre_idle.long_idle);

            bins x8_upper_short = binsof(cp_lane_map.x8_upper) && binsof(cp_pre_idle.short_idle);
            bins x8_upper_long  = binsof(cp_lane_map.x8_upper) && binsof(cp_pre_idle.long_idle);

            bins x4_lower_short = binsof(cp_lane_map.x4_lower) && binsof(cp_pre_idle.short_idle);
            bins x4_lower_long  = binsof(cp_lane_map.x4_lower) && binsof(cp_pre_idle.long_idle);

            bins x4_upper_short = binsof(cp_lane_map.x4_upper) && binsof(cp_pre_idle.short_idle);
            bins x4_upper_long  = binsof(cp_lane_map.x4_upper) && binsof(cp_pre_idle.long_idle);
        }

        // --- TX-IO-04, TX-IO-12, TX-PATH46 (continuous bursts): Consecutive zero-bubble back-to-back flit bursts x legal lane map ---
        cp_consec_flits: coverpoint consec_flit_cnt {
            bins single          = {1};
            bins two             = {2};
            bins burst_3_49      = {[3:49]};
            bins burst_50_plus   = {[50:$]};
        }

        cross_b2b_x_map: cross cp_lane_map, cp_consec_flits {
            bins x16_1         = binsof(cp_lane_map.x16) && binsof(cp_consec_flits.single);
            bins x16_2         = binsof(cp_lane_map.x16) && binsof(cp_consec_flits.two);
            bins x16_3_49      = binsof(cp_lane_map.x16) && binsof(cp_consec_flits.burst_3_49);
            bins x16_50_plus   = binsof(cp_lane_map.x16) && binsof(cp_consec_flits.burst_50_plus);

            bins x8_lower_1         = binsof(cp_lane_map.x8_lower) && binsof(cp_consec_flits.single);
            bins x8_lower_2         = binsof(cp_lane_map.x8_lower) && binsof(cp_consec_flits.two);
            bins x8_lower_3_49      = binsof(cp_lane_map.x8_lower) && binsof(cp_consec_flits.burst_3_49);
            bins x8_lower_50_plus   = binsof(cp_lane_map.x8_lower) && binsof(cp_consec_flits.burst_50_plus);

            bins x8_upper_1         = binsof(cp_lane_map.x8_upper) && binsof(cp_consec_flits.single);
            bins x8_upper_2         = binsof(cp_lane_map.x8_upper) && binsof(cp_consec_flits.two);
            bins x8_upper_3_49      = binsof(cp_lane_map.x8_upper) && binsof(cp_consec_flits.burst_3_49);
            bins x8_upper_50_plus   = binsof(cp_lane_map.x8_upper) && binsof(cp_consec_flits.burst_50_plus);

            bins x4_lower_1         = binsof(cp_lane_map.x4_lower) && binsof(cp_consec_flits.single);
            bins x4_lower_2         = binsof(cp_lane_map.x4_lower) && binsof(cp_consec_flits.two);
            bins x4_lower_3_49      = binsof(cp_lane_map.x4_lower) && binsof(cp_consec_flits.burst_3_49);
            bins x4_lower_50_plus   = binsof(cp_lane_map.x4_lower) && binsof(cp_consec_flits.burst_50_plus);

            bins x4_upper_1         = binsof(cp_lane_map.x4_upper) && binsof(cp_consec_flits.single);
            bins x4_upper_2         = binsof(cp_lane_map.x4_upper) && binsof(cp_consec_flits.two);
            bins x4_upper_3_49      = binsof(cp_lane_map.x4_upper) && binsof(cp_consec_flits.burst_3_49);
            bins x4_upper_50_plus   = binsof(cp_lane_map.x4_upper) && binsof(cp_consec_flits.burst_50_plus);
        }
    endgroup

    //==================================================
    // RDI x LTSM Cross Coverage (TX-IO-02, TX-PATH42, 44, 46)
    // Sampled via sample_cross_rdi_ltsm() once both monitors have reported on the same i_clk_l edge
    //==================================================
    covergroup rdi_ltsm_cvg;
        option.per_instance = 1;
        option.at_least     = 1;

        cp_tx_encoding: coverpoint state_encodings {
            bins active       = { ENC_ACTIVE };
            bins non_active[] = {
                ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
                ENC_MBINIT_REPAIRCLK, ENC_MBINIT_REPAIRCLK_PAT_GEN,
                ENC_MBINIT_REPAIRVAL, ENC_MBINIT_REPAIRVAL_PAT_GEN,
                ENC_MBINIT_REVERSAL, ENC_MBINIT_REVERSAL_PER_LANE, ENC_MBINIT_REVERSAL_APPLY,
                ENC_MBINIT_REPAIRMB, ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,
                ENC_MBTRAIN_VALVREF, ENC_MBTRAIN_DATAVREF,
                ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL,
                ENC_MBTRAIN_VALTRAINVREF, ENC_MBTRAIN_RXDESKEW, ENC_MBTRAIN_DTC2,
                ENC_MBTRAIN_LINKSPEED, ENC_MBTRAIN_REPAIR, ENC_MBTRAIN_REPAIR_APPLY_DEGRADE,
                ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_TXSELFCAL,
                ENC_PHYRETRAIN, ENC_TRAINERROR,
                ENC_MBTRAIN_VALTRAINCENTER, ENC_MBTRAIN_DATATRAINVREF,
                ENC_LINKINIT, ENC_L1,
                ENC_TX_EYE_LFSR_CLEAR, ENC_TX_EYE_PAT_GEN,
                ENC_RX_EYE_LFSR_CLEAR, ENC_RX_EYE_PAT_GEN
            };
        }

        cp_pl_trdy: coverpoint rdi_pl_trdy {
            bins high = {1};
            bins low  = {0};
        }
        lane_map: coverpoint rdi_lane_map_code{
            bins legal[]   = {[1:5]};
        }

        cp_halfrate: coverpoint half_rate_e {
            bins diff_clk = { DIFFERENTAIL_CLOCK };
            bins quad_clk = { QUADRATURE_CLOCK };
        }
        // TX-IO-02: o_pl_trdy must be low in every non-ACTIVE state while LP drives (irdy && valid)
        encoding_x_trdy: cross cp_tx_encoding, cp_pl_trdy iff (rdi_lp_irdy && rdi_lp_valid) {
            bins active_trdy_high             = binsof(cp_tx_encoding.active)     && binsof(cp_pl_trdy.high);
            bins active_trdy_low              = binsof(cp_tx_encoding.active)     && binsof(cp_pl_trdy.low);
            illegal_bins non_active_trdy_high = binsof(cp_tx_encoding.non_active) && binsof(cp_pl_trdy.high);
        }

        // TX-PATH42, TX-PATH44 (degraded modes), TX-PATH46 (active bursts): Accepted flit in ACTIVE across all 5 legal lane maps x both clock modes
        active_x_map_x_halfrate: cross cp_tx_encoding, lane_map, cp_halfrate
            iff (rdi_lp_irdy && rdi_lp_valid && rdi_pl_trdy) {
            bins x16_diff      = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b011} && binsof(cp_halfrate.diff_clk);
            bins x16_quad      = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b011} && binsof(cp_halfrate.quad_clk);

            bins x8_lower_diff = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b001} && binsof(cp_halfrate.diff_clk);
            bins x8_lower_quad = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b001} && binsof(cp_halfrate.quad_clk);

            bins x8_upper_diff = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b010} && binsof(cp_halfrate.diff_clk);
            bins x8_upper_quad = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b010} && binsof(cp_halfrate.quad_clk);

            bins x4_lower_diff = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b100} && binsof(cp_halfrate.diff_clk);
            bins x4_lower_quad = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b100} && binsof(cp_halfrate.quad_clk);

            bins x4_upper_diff = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b101} && binsof(cp_halfrate.diff_clk);
            bins x4_upper_quad = binsof(cp_tx_encoding.active) && binsof(lane_map) intersect {3'b101} && binsof(cp_halfrate.quad_clk);

            ignore_bins other  = binsof(cp_tx_encoding.non_active);
        }
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ltsm_cvg             = new();
        tx_lanes_cvg         = new();
        rdi_cvg              = new();
        rdi_flit_traffic_cvg = new();
        rdi_ltsm_cvg         = new();
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        imp_ltsm = new("imp_ltsm", this);
        imp_tx_link = new ("imp_tx_link", this);
        imp_rdi = new("imp_rdi", this);
    endfunction

    //==================================================
    // LTSM WRITE
    //==================================================
    virtual function void write_ltsm(ltsm_seq_item t);
        logic [8:0]     enc_bits;
        ltsm_lane_ctx_t ctx;

        m_ltsm_seen     = 1'b1;
        m_ltsm_time     = $time;
        state_encodings = t.i_tx_encoding;
        map_encodings   = t.i_lane_map_code;
        half_rate_e     = t.i_halfrate;
        m_tx_done       = t.o_tx_done;
        ltsm_cvg.sample();
        sample_cross_rdi_ltsm();

        // Track parent main state
        enc_bits = t.i_tx_encoding;
        if (t.reset || (t.i_tx_encoding == ENC_RESET)) begin
            m_parent_state_q = ENC_RESET;
            m_applied_map_q  = DEGRADE_TO_0_15_LANES;
        end else if ((enc_bits[8:7] != 2'b11) && (enc_bits[2:0] == 3'b000)) begin
            m_parent_state_q = t.i_tx_encoding;
        end

        ctx.enc          = t.i_tx_encoding;
        ctx.parent_state = (enc_bits[8:7] == 2'b11) ? m_parent_state_q
                                                    : ltsm_encodings_e'({enc_bits[8:3], 3'b000});
        ctx.applied_map  = m_applied_map_q; // Active lane map during i_clk_l cycle
        ctx.halfrate     = t.i_halfrate;
        ltsm_ctx_q.push_back(ctx);

        // tx_controller latches new lane_mask_q on posedge i_clk_l of APPLY_DEGRADE (takes effect next cycle)
        if ((t.i_tx_encoding == ENC_MBINIT_REPAIRMB_APPLY_DEGRADE || t.i_tx_encoding == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE) &&
            (t.i_lane_map_code inside {DEGRADE_TO_0_7_LANES, DEGRADE_TO_8_15_LANES, DEGRADE_TO_0_15_LANES,
                                       DEGRADE_TO_0_3_LANES, DEGRADE_TO_4_7_LANES})) begin
            m_applied_map_q = t.i_lane_map_code;
        end

        sample_cross_lanes();
    endfunction
    
    //==================================================
    // Link WRITE
    //==================================================
    virtual function void write_tx_link(link_seq_item t);
        m_tx_link_seen = 1'b1;
        link_pkt_q.push_back(t);
        sample_cross_lanes();
    endfunction

    //==================================================
    // RDI WRITE
    //==================================================
    virtual function void write_rdi(rdi_seq_item t);
        m_rdi_seen        = 1'b1;
        m_rdi_time        = $time;
        rdi_reset         = t.i_reset;
        rdi_lp_irdy       = t.i_lp_irdy;
        rdi_lp_valid      = t.i_lp_valid;
        rdi_pl_trdy       = t.o_pl_trdy;
        rdi_lane_map_code = t.i_lane_map_code;

        // Classify 2048-bit payload directly from transaction without storing a 2048-bit copy
        if      (t.i_lp_data === {2048{1'b1}})                 data_pat = rdi_seq_item::FLIT_ALL_ONES;
        else if (t.i_lp_data === {2048{1'b0}})                 data_pat = rdi_seq_item::FLIT_ALL_ZEROS;
        else if (t.i_lp_data === {256{8'hAA}})                 data_pat = rdi_seq_item::FLIT_ALT_AA;
        else if (t.i_lp_data === {256{8'h55}})                 data_pat = rdi_seq_item::FLIT_ALT_55;
        else if (t.i_lp_data === rdi_seq_item::INC_BYTES_FLIT) data_pat = rdi_seq_item::FLIT_INC_BYTES;
        else                                                   data_pat = rdi_seq_item::FLIT_RANDOM;

        // Sample per-cycle RDI coverage (TX-IO-01, 03, 06-12, TX-PATH43, 44, 46)
        rdi_cvg.sample();
        sample_cross_rdi_ltsm();
        // Update state counters and sample per-accepted-flit coverage (TX-IO-04, 05, 14, 16, TX-PATH43, 46)
        if (rdi_reset) begin
            // Clear all counters during reset
            irdy_only_cnt   = 0;
            valid_only_cnt  = 0;
            valid_wait_cnt  = 0;
            idle_cnt        = 0;
            consec_flit_cnt = 0;
        end else if (!rdi_lp_irdy && !rdi_lp_valid) begin
            // Idle gap: break any b2b burst, clear handshake counters, and count idle cycles
            irdy_only_cnt   = 0;
            valid_only_cnt  = 0;
            valid_wait_cnt  = 0;
            idle_cnt++;
            consec_flit_cnt = 0;
        end else if (rdi_lp_irdy && rdi_lp_valid && rdi_pl_trdy) begin
            // Flit accepted: latch timing/idle/burst metrics, sample once, then reset cycle counters
            irdy_to_valid_delay = irdy_only_cnt - valid_only_cnt;
            valid_to_trdy_delay = valid_wait_cnt;
            pre_idle_len        = idle_cnt;

            if (consec_flit_cnt > 0 && rdi_lane_map_code === prev_lane_map) begin
                consec_flit_cnt++;
            end else begin
                consec_flit_cnt = 1;
            end
            prev_lane_map = rdi_lane_map_code;

            rdi_flit_traffic_cvg.sample();

            irdy_only_cnt  = 0;
            valid_only_cnt = 0;
            valid_wait_cnt = 0;
            idle_cnt       = 0;
        end else begin
            // Pre-acceptance phase: track lead/lag skew and o_pl_trdy backpressure (preserve idle_cnt)
            // Dropping either irdy or valid breaks a zero-bubble back-to-back burst; trdy stalls do not
            if (!rdi_lp_irdy || !rdi_lp_valid) consec_flit_cnt = 0;

            if (rdi_lp_irdy && !rdi_lp_valid) begin
                irdy_only_cnt++;
                valid_only_cnt = 0;
            end else if (!rdi_lp_irdy && rdi_lp_valid) begin
                valid_only_cnt++;
                irdy_only_cnt = 0;
            end

            if (rdi_lp_valid && !rdi_pl_trdy) valid_wait_cnt++;
        end

    endfunction

    local function bit data_is_low_for_map(ltsm_map_encodings_e map, logic [15:0] data);
        case (map)
            DEGRADE_TO_0_15_LANES: return (data === 16'h0000);
            DEGRADE_TO_0_7_LANES : return (data[7:0]  === 8'h00) && (data[15:8] === 8'bz);
            DEGRADE_TO_8_15_LANES: return (data[15:8] === 8'h00) && (data[7:0]  === 8'bz);
            DEGRADE_TO_0_3_LANES : return (data[3:0]  === 4'h0)  && (data[15:4] === 12'bz);
            DEGRADE_TO_4_7_LANES : return (data[7:4]  === 4'h0)  && (data[15:8] === 8'bz) && (data[3:0] === 4'bz);
            default              : return 1'b0;
        endcase
    endfunction

    local function void sample_cross_lanes();
        ltsm_lane_ctx_t ctx;
        link_seq_item   pkt;
        int   actual_pattern;
        logic exp_clkn_low;
        bit   clkp_all_low,  clkp_all_z;
        bit   clkn_all_low,  clkn_all_z;
        bit   track_all_low, track_all_z;
        bit   valid_all_low, valid_all_z;
        bit   data_all_low,  data_all_z;

        while (ltsm_ctx_q.size() > 0 && link_pkt_q.size() > 0) begin
            ctx = ltsm_ctx_q.pop_front();
            pkt = link_pkt_q.pop_front();

            //skip sampling dummy latency-absorption items
            if (pkt.is_dummy || pkt.valid_beats <= 0) continue;

            clkp_all_low  = 1'b1; clkp_all_z  = 1'b1;
            clkn_all_low  = 1'b1; clkn_all_z  = 1'b1;
            track_all_low = 1'b1; track_all_z = 1'b1;
            valid_all_low = 1'b1; valid_all_z = 1'b1;
            data_all_low  = 1'b1; data_all_z  = 1'b1;

            //skip first 8 i_dclk ui, taking into accout quadrature mode & synchronizer latency
            actual_pattern      = (pkt.valid_beats > 8) ? (pkt.valid_beats - 9) : (pkt.valid_beats - 1);
            exp_clkn_low = (ctx.halfrate == DIFFERENTAIL_CLOCK) ? 1'b1 : 1'b0;

            for (int cyc = 0; cyc <= actual_pattern; cyc++) begin
                if (pkt.o_clk_p[cyc] !== 1'b0)         clkp_all_low  = 1'b0;
                if (pkt.o_clk_p[cyc] !== 1'bz)         clkp_all_z    = 1'b0;

                if (pkt.o_clk_n[cyc] !== exp_clkn_low) clkn_all_low  = 1'b0;
                if (pkt.o_clk_n[cyc] !== 1'bz)         clkn_all_z    = 1'b0;

                if (pkt.o_track[cyc] !== 1'b0)         track_all_low = 1'b0;
                if (pkt.o_track[cyc] !== 1'bz)         track_all_z   = 1'b0;

                if (pkt.o_valid[cyc] !== 1'b0)         valid_all_low = 1'b0;
                if (pkt.o_valid[cyc] !== 1'bz)         valid_all_z   = 1'b0;

                if (!data_is_low_for_map(ctx.applied_map, pkt.o_data_out[cyc])) data_all_low = 1'b0;
                if (pkt.o_data_out[cyc] !== 16'bz)                              data_all_z   = 1'b0;
            end

            lane_state        = ctx.enc;
            lane_parent_state = ctx.parent_state;
            clk_p_status      = clkp_all_low  ? LANE_ALL_LOW : (clkp_all_z  ? LANE_ALL_Z : LANE_ACTIVE_OR_ERR);
            clk_n_status      = clkn_all_low  ? LANE_ALL_LOW : (clkn_all_z  ? LANE_ALL_Z : LANE_ACTIVE_OR_ERR);
            track_status      = track_all_low ? LANE_ALL_LOW : (track_all_z ? LANE_ALL_Z : LANE_ACTIVE_OR_ERR);
            valid_status      = valid_all_low ? LANE_ALL_LOW : (valid_all_z ? LANE_ALL_Z : LANE_ACTIVE_OR_ERR);
            data_status       = data_all_low  ? LANE_ALL_LOW : (data_all_z  ? LANE_ALL_Z : LANE_ACTIVE_OR_ERR);
            tx_lanes_cvg.sample();
        end
    endfunction

    local function void sample_cross_rdi_ltsm();
        if (m_ltsm_seen && m_rdi_seen && (m_ltsm_time == m_rdi_time)) begin
            rdi_ltsm_cvg.sample();
        end
    endfunction
    
endclass