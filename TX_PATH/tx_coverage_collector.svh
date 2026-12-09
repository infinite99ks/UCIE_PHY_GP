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

    // signals from tx_to_link agent
    logic clk_p_lane;
    logic clk_n_lane;
    logic track_lane;
    logic valid_lane;
    logic [15:0] data_lanes;

    // Readiness flags for cross coverage across two separate monitors
    bit m_ltsm_seen;
    bit m_tx_link_seen;

    covergroup ltsm_cvg;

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
            bins other_states = default;
        }

        // State Transitions
        cp_transitions: coverpoint state_encodings {
            bins eye_tx_transition = (ENC_TX_EYE_LFSR_CLEAR=>ENC_TX_EYE_PAT_GEN);
            bins eye_rx_transition = (ENC_RX_EYE_LFSR_CLEAR=>ENC_RX_EYE_PAT_GEN);
            bins first_states_trans = (ENC_RESET=> ENC_SBINIT=> ENC_MBINIT_PARAM=> ENC_MBINIT_CAL);
            // ---MBINIT.REPAIRCLK (TX-PATH04)
            bins mbinit_repairclk_to_pattern_trans     = (ENC_MBINIT_REPAIRCLK => ENC_MBINIT_REPAIRCLK_PAT_GEN);
            // ---MBINIT.REPAIRVAL (TX-PATH07)
            bins mbinit_repairval_to_pattern_trans     = (ENC_MBINIT_REPAIRVAL => ENC_MBINIT_REPAIRVAL_PAT_GEN);

            // ---MBINIT.REVERSALMB (TX-PATH11, TX-PATH12)
            bins mbinit_reversal_pat_to_apply_trans    = (ENC_MBINIT_REVERSAL_PER_LANE => ENC_MBINIT_REVERSAL_APPLY);
            bins mbinit_reversal_apply_to_pat_trans    = (ENC_MBINIT_REVERSAL_APPLY => ENC_MBINIT_REVERSAL_PER_LANE);

            // ---MBINIT.REPAIRMB (TX-PATH15 .. TX-PATH22)
            bins mbinit_repairmb_to_pat_trans          = (ENC_MBINIT_REPAIRMB => ENC_TX_EYE_LFSR_CLEAR=> ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_pat_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_TX_EYE_LFSR_CLEAR=>ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_err_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_TRAINERROR);

            // ---MBTRAIN.VALVREF (TX-PATH24)
            bins mbtrain_valvref_to_rx_pat_trans       = (ENC_MBTRAIN_VALVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.DATAVREF (TX-PATH26, TX-PATH27)
            bins mbtrain_datavref_to_rx_pat_trans      = (ENC_MBTRAIN_DATAVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.SPEEDIDLE entries (TX-PATH29)
            bins datavref_to_speedidle_trans           = (ENC_MBTRAIN_DATAVREF => ENC_MBTRAIN_SPEEDIDLE);
            bins l1_to_speedidle_trans                 = (ENC_L1 => ENC_MBTRAIN_SPEEDIDLE);
            bins linkspeed_to_speedidle_trans          = (ENC_MBTRAIN_LINKSPEED => ENC_MBTRAIN_SPEEDIDLE);
            //bins phyretrain_to_speedidle_trans         = (ENC_PHYRETRAIN => ENC_MBTRAIN_SPEEDIDLE);

            // ---MBTRAIN.VALTRAINCENTER (TX-PATH32)
            bins valtraincenter_to_tx_pat_seq_trans    = (ENC_MBTRAIN_VALTRAINCENTER => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins valtraincenter_to_tx_pat_direct_trans = (ENC_MBTRAIN_VALTRAINCENTER => ENC_TX_EYE_PAT_GEN);

            // ---MBTRAIN.VALTRAINVREF (TX-PATH33)
            bins valtrainvref_to_rx_pat_seq_trans      = (ENC_MBTRAIN_VALTRAINVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);
            bins valtrainvref_to_rx_pat_direct_trans   = (ENC_MBTRAIN_VALTRAINVREF => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.DATATRAINCENTER1 / DATATRAINVREF / DATATRAINCENTER2 (TX-PATH35)
            bins dtc1_to_tx_pat_trans                  = (ENC_MBTRAIN_DTC1 => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins dtc2_to_tx_pat_trans                  = (ENC_MBTRAIN_DTC2 => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            bins datatrainvref_to_rx_pat_trans         = (ENC_MBTRAIN_DATATRAINVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.RXDESKEW (TX-PATH36)
            bins rxdeskew_to_rx_pat_trans              = (ENC_MBTRAIN_RXDESKEW => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);
            // ---MBTRAIN.LINKSPEED (TX-PATH38)
            bins linkspeed_to_tx_pat_trans             = (ENC_MBTRAIN_LINKSPEED => ENC_TX_EYE_LFSR_CLEAR => ENC_TX_EYE_PAT_GEN);
            // ---MBTRAIN.REPAIR (TX-PATH39)
            bins mbtrain_repair_to_apply_trans         = (ENC_MBTRAIN_REPAIR => ENC_MBTRAIN_REPAIR_APPLY_DEGRADE);
            // ---PHYRETRAIN from ACTIVE (TX-PATH40)
            bins active_to_phyretrain_trans            = (ENC_ACTIVE => ENC_PHYRETRAIN);
            // ---PHYRETRAIN Exit Transitions
            bins phyretrain_to_txselfcal_trans = (ENC_PHYRETRAIN => ENC_MBTRAIN_TXSELFCAL);
            bins phyretrain_to_speedidle_trans = (ENC_PHYRETRAIN => ENC_MBTRAIN_SPEEDIDLE);
            bins phyretrain_to_repair_trans    = (ENC_PHYRETRAIN => ENC_MBTRAIN_REPAIR);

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
                ENC_PHYRETRAIN,ENC_MBTRAIN_VALTRAINCENTER, ENC_MBTRAIN_DATATRAINVREF,
                ENC_LINKINIT, ENC_ACTIVE, ENC_L1,
                ENC_TX_EYE_LFSR_CLEAR, ENC_TX_EYE_PAT_GEN,
                ENC_RX_EYE_LFSR_CLEAR, ENC_RX_EYE_PAT_GEN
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
            bins other                = {DEGRADE_NOT_POSSIBLE,DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES,DEGRADE_TO_0_3_LANES,DEGRADE_TO_4_7_LANES,DEGRADE_TO_0_15_LANES}; 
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
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} && binsof(cp_tx_done.transition);
            ignore_bins non_repairclk = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN};
        }

        //------ MBINIT.REPAIRVAL (TX-PATH07, TX-PATH08) ------
        cross_mbinit_repairval: cross cp_states, cp_halfrate, cp_tx_done {
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN} && binsof(cp_tx_done.transition);
            ignore_bins non_repairval = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN};
        }

        //------ MBINIT.REVERSALMB (TX-PATH10, TX-PATH12, TX-PATH13) ------
        cross_mbinit_reversal: cross cp_states, cp_halfrate, cp_tx_done {
            bins per_lane_id_done = binsof(cp_states.required_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE} && binsof(cp_tx_done.transition);
            ignore_bins non_reversal = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REVERSAL_PER_LANE};
        }

        //------ MBINIT.REPAIRMB (TX-PATH15 .. TX-PATH22) ------
        cross_mbinit_repairmb_apply: cross cp_states, cp_map_e {
            bins apply_degrade_maps = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE} && binsof(cp_map_e.other);
            ignore_bins non_apply   = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRMB_APPLY_DEGRADE};
        }

        cross_mbinit_repairmb_pat: cross cp_states, cp_map_e, cp_halfrate, cp_tx_done {
            bins post_degrade_pat_done =
                binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN, ENC_TX_EYE_LFSR_CLEAR}
                && binsof(cp_tx_done.transition)
                && binsof(cp_map_e.other);
            ignore_bins non_repairmb_pat =
                !binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN, ENC_TX_EYE_LFSR_CLEAR};
        }

        //------ MBTRAIN.VALVREF (TX-PATH24)/ MBTRAIN.DATAVREF (TX-PATH27)/MBTRAIN.VALTRAINVREF (TX-PATH33)/DATATRAINVREF ------
        cross_mbtrain_valvref_datavref: cross cp_states, cp_tx_done {
            bins valvref_pat_done =
                binsof(cp_states.required_states) intersect {ENC_RX_EYE_PAT_GEN, ENC_RX_EYE_LFSR_CLEAR}
                && binsof(cp_tx_done.transition);
            ignore_bins non_valvref =
                !binsof(cp_states.required_states) intersect {ENC_RX_EYE_PAT_GEN, ENC_RX_EYE_LFSR_CLEAR};
        }
        //------ MBTRAIN.VALTRAINCENTER (TX-PATH32)/MBTRAIN.DATATRAINCENTER1 /MBTRAIN.DATATRAINCENTER2 /MBTRAIN.LINKSPEED (TX-PATH38)------
        cross_mbtrain_valtraincenter: cross cp_states, cp_tx_done {
            bins valtraincenter_pat_done =
                binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN, ENC_TX_EYE_LFSR_CLEAR}
                && binsof(cp_tx_done.transition);
            ignore_bins non_valtraincenter =
                !binsof(cp_states.required_states) intersect {ENC_TX_EYE_PAT_GEN, ENC_TX_EYE_LFSR_CLEAR};
        }
       
        //------ MBTRAIN.REPAIR (TX-PATH39) ------
        cross_mbtrain_repair: cross cp_states, cp_map_e {
            bins repair_apply_maps = binsof(cp_states.required_states) intersect {ENC_MBTRAIN_REPAIR_APPLY_DEGRADE};
            ignore_bins non_repair = !binsof(cp_states.required_states) intersect {ENC_MBTRAIN_REPAIR_APPLY_DEGRADE};
        }

        // //------ PHYRETRAIN Exit Transitions ------
        // cross_phyretrain_exit: cross cp_transitions, cp_tx_done {
        //     bins exit_done = (binsof(cp_transitions.phyretrain_to_txselfcal_trans)||binsof(cp_transitions.phyretrain_to_speedidle_trans) ||binsof(cp_transitions.phyretrain_to_repair_trans) )&& binsof(cp_tx_done.transition);
        //     ignore_bins non_phyretrain_exit = !(binsof(cp_transitions.phyretrain_to_txselfcal_trans) || binsof(cp_transitions.phyretrain_to_speedidle_trans) || binsof(cp_transitions.phyretrain_to_repair_trans));
        // }

        //------ PHYRETRAIN Repair Exit x Lane Map ------
        cross_phyretrain_repair_map: cross cp_transitions, cp_map_e {
            bins repair_maps = binsof(cp_transitions.phyretrain_to_repair_trans) && binsof(cp_map_e.other);
            ignore_bins non_repair_exit = !binsof(cp_transitions.phyretrain_to_repair_trans);
        }
    endgroup

    covergroup tx_lanes_cvg;
        cp_lane_state: coverpoint state_encodings {
            bins held_low_states[] = { ENC_MBTRAIN_SPEEDIDLE , ENC_MBTRAIN_REPAIR , ENC_LINKINIT , ENC_PHYRETRAIN};
            bins tri_states[] = { ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM , ENC_MBINIT_CAL , ENC_MBTRAIN_TXSELFCAL , ENC_L1 , ENC_TRAINERROR};
            bins others[]  = default;
            }

        cp_clkp_lane: coverpoint clk_p_lane {
            bins low      = {1'b0};
            bins tri_state = {1'bz};
            bins other     = default;
        }
        cp_clkn_lane: coverpoint clk_n_lane {
            bins low      = {1'b0};
            bins tri_state = {1'bz};
            bins other     = default;
        }
        cp_track_lane: coverpoint track_lane {
            bins low      = {1'b0};
            bins tri_state = {1'bz};
            bins other     = default;
        }
        cp_valid_lane: coverpoint valid_lane {
            bins low      = {1'b0};
            bins tri_state = {1'bz};
            bins other     = default;
        }
        cp_data_lanes: coverpoint data_lanes {
            bins low      = {16'b0};
            bins tri_state = {16'bz};
            bins other     = default;
        }

        cp_lane_zz: cross cp_lane_state , cp_clkp_lane , cp_clkn_lane , cp_track_lane , cp_valid_lane , cp_data_lanes
        iff (m_ltsm_seen && m_tx_link_seen){
            bins all_zz             = binsof (cp_lane_state.tri_states) && binsof (cp_clkp_lane.tri_state) && binsof (cp_clkn_lane.tri_state)&& binsof (cp_track_lane.tri_state) && binsof (cp_valid_lane.tri_state) && binsof (cp_data_lanes.tri_state);
            ignore_bins not_zz       = !binsof(cp_lane_state.tri_states);
            illegal_bins invalid_clk_p = binsof(cp_lane_state.tri_states) && !binsof(cp_clkp_lane.tri_state);
            illegal_bins invalid_clk_n = binsof(cp_lane_state.tri_states) && !binsof(cp_clkn_lane.tri_state);
            illegal_bins invalid_track = binsof(cp_lane_state.tri_states) && !binsof(cp_track_lane.tri_state);
            illegal_bins invalid_valid = binsof(cp_lane_state.tri_states) && !binsof(cp_valid_lane.tri_state);
            illegal_bins invalid_data  = binsof(cp_lane_state.tri_states) && !binsof(cp_data_lanes.tri_state);
        }

        cp_lane_low: cross cp_lane_state , cp_clkp_lane , cp_clkn_lane , cp_track_lane , cp_valid_lane , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins all_low            = binsof (cp_lane_state.held_low_states) && binsof (cp_clkp_lane.low) && binsof (cp_clkn_lane.low)&& binsof (cp_track_lane.low) && binsof (cp_valid_lane.low) && binsof (cp_data_lanes.low);
            ignore_bins not_low      = !binsof(cp_lane_state.held_low_states);
            illegal_bins invalid_clk_p = binsof(cp_lane_state.held_low_states) && !binsof(cp_clkp_lane.low);
            illegal_bins invalid_clk_n = binsof(cp_lane_state.held_low_states) && !binsof(cp_clkn_lane.low);
            illegal_bins invalid_track = binsof(cp_lane_state.held_low_states) && !binsof(cp_track_lane.low);
            illegal_bins invalid_valid = binsof(cp_lane_state.held_low_states) && !binsof(cp_valid_lane.low);
            illegal_bins invalid_data  = binsof(cp_lane_state.held_low_states) && !binsof(cp_data_lanes.low);
        }

        cp_mbinit_repairclk: cross cp_lane_state , cp_valid_lane , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins tri_state_data_valid =  binsof (cp_lane_state) intersect {ENC_MBINIT_REPAIRCLK} && binsof (cp_valid_lane.tri_state) && binsof (cp_data_lanes.tri_state);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBINIT_REPAIRCLK};
            illegal_bins invalid_valid = binsof(cp_lane_state) intersect {ENC_MBINIT_REPAIRCLK} && !binsof(cp_valid_lane.tri_state);
            illegal_bins invalid_data  = binsof(cp_lane_state) intersect {ENC_MBINIT_REPAIRCLK} && !binsof(cp_data_lanes.tri_state);
        }
        cp_mbinit_repairval: cross cp_lane_state , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins low_state_data       =  binsof (cp_lane_state) intersect {ENC_MBINIT_REPAIRVAL} && binsof (cp_data_lanes.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBINIT_REPAIRVAL};
            illegal_bins invalid_set   =  binsof (cp_lane_state) intersect {ENC_MBINIT_REPAIRVAL} && !binsof (cp_data_lanes.low);
        }

        cp_mbinit_reversal_repairmb: cross cp_lane_state , cp_track_lane 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins low_state_data       = binsof(cp_lane_state) intersect {ENC_MBINIT_REVERSAL, ENC_MBINIT_REPAIRMB} && binsof(cp_track_lane.low);
            ignore_bins not_repairclk = !binsof(cp_lane_state) intersect {ENC_MBINIT_REVERSAL, ENC_MBINIT_REPAIRMB};
            illegal_bins invalid_set  = binsof(cp_lane_state) intersect {ENC_MBINIT_REVERSAL, ENC_MBINIT_REPAIRMB} && !binsof(cp_track_lane.low);
        }
        cp_mbtrain_valvref: cross cp_lane_state , cp_valid_lane , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins tri_state_data_valid =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_VALVREF} && binsof (cp_valid_lane.low) && binsof (cp_data_lanes.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_VALVREF};
            illegal_bins invalid_valid = binsof(cp_lane_state) intersect {ENC_MBTRAIN_VALVREF} && !binsof(cp_valid_lane.low);
            illegal_bins invalid_data  = binsof(cp_lane_state) intersect {ENC_MBTRAIN_VALVREF} && !binsof(cp_data_lanes.low);
        }
        cp_mbtrain_datavref: cross cp_lane_state , cp_track_lane 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins low_state_data       =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_DATAVREF} && binsof (cp_track_lane.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_DATAVREF};
            illegal_bins invalid_set   = binsof (cp_lane_state) intersect {ENC_MBTRAIN_DATAVREF} && !binsof (cp_track_lane.low);
        }
        cp_mbtrain_rxcal: cross cp_lane_state , cp_valid_lane , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins tri_state_data_valid =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_RXCLKCAL} && binsof (cp_valid_lane.low) && binsof (cp_data_lanes.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_RXCLKCAL};
            illegal_bins invalid_valid = binsof(cp_lane_state) intersect {ENC_MBTRAIN_RXCLKCAL} && !binsof(cp_valid_lane.low);
            illegal_bins invalid_data  = binsof(cp_lane_state) intersect {ENC_MBTRAIN_RXCLKCAL} && !binsof(cp_data_lanes.low);
        }
        cp_mbtrain_valtraincenter: cross cp_lane_state , cp_track_lane , cp_data_lanes 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins tri_state_data_valid =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_VALTRAINCENTER} && binsof (cp_track_lane.low) && binsof (cp_data_lanes.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_VALTRAINCENTER};
            illegal_bins invalid_track = binsof(cp_lane_state) intersect {ENC_MBTRAIN_VALTRAINCENTER} && !binsof(cp_track_lane.low);
            illegal_bins invalid_data  = binsof(cp_lane_state) intersect {ENC_MBTRAIN_VALTRAINCENTER} && !binsof(cp_data_lanes.low);
        }
        cp_mbtrain_datatrain: cross cp_lane_state , cp_track_lane 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins low_state_data       =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_DTC1 ,ENC_MBTRAIN_DATATRAINVREF,ENC_MBTRAIN_DTC2} && binsof (cp_track_lane.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_DTC1 ,ENC_MBTRAIN_DATATRAINVREF , ENC_MBTRAIN_DTC2};
            illegal_bins invalid_set   = binsof (cp_lane_state) intersect {ENC_MBTRAIN_DTC1, ENC_MBTRAIN_DATATRAINVREF, ENC_MBTRAIN_DTC2} && !binsof (cp_track_lane.low);
        }
        cp_mbtrain_linkspeed: cross cp_lane_state , cp_track_lane 
        iff (m_ltsm_seen && m_tx_link_seen) {
            bins low_state_data       =  binsof (cp_lane_state) intersect {ENC_MBTRAIN_LINKSPEED} && binsof (cp_track_lane.low);
            ignore_bins not_repairclk  =  !binsof (cp_lane_state) intersect {ENC_MBTRAIN_LINKSPEED};
            illegal_bins invalid_set   = binsof (cp_lane_state) intersect {ENC_MBTRAIN_LINKSPEED} && !binsof (cp_track_lane.low);
        }

    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ltsm_cvg = new();
        tx_lanes_cvg= new();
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
        m_ltsm_seen     = 1'b1;
        state_encodings = t.i_tx_encoding;
        map_encodings   = t.i_lane_map_code;
        half_rate_e     = t.i_halfrate;
        m_tx_done       = t.o_tx_done;
        ltsm_cvg.sample();
        sample_cross_lanes();
    endfunction
    
    //==================================================
    // Link WRITE
    //==================================================
    virtual function void write_tx_link(link_seq_item t);
        m_tx_link_seen = 1'b1;
        clk_p_lane = t.o_clk_p;
        clk_n_lane = t.o_clk_n;
        track_lane = t.o_track;
        valid_lane = t.o_valid;
        data_lanes = t.o_data_out;
        sample_cross_lanes();
    endfunction

    //==================================================
    // RDI WRITE
    //==================================================
    virtual function void write_rdi(rdi_seq_item t);
        // To be implemented
    endfunction

    local function void sample_cross_lanes();
        if (m_ltsm_seen && m_tx_link_seen) begin
            tx_lanes_cvg.sample();
        end
    endfunction
    
endclass