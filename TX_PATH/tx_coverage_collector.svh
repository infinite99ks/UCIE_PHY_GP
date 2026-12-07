import uvm_pkg::*;
import ltsm_shared_pkg::*;
`include "uvm_macros.svh"

`uvm_analysis_imp_decl(_ltsm)

class tx_coverage_collector extends uvm_component;
    `uvm_component_utils(tx_coverage_collector)
    
    uvm_analysis_imp_ltsm #(ltsm_seq_item, tx_coverage_collector) imp_ltsm;

    ltsm_encodings_e     state_encodings;
    ltsm_map_encodings_e map_encodings;
    half_rate_enable_e   half_rate_e;
    logic                m_tx_done;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ltsm_cvg = new();
    endfunction
    
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        imp_ltsm = new("imp_ltsm", this);
    endfunction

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
            // ---MBINIT.REPAIRCLK (TX-PATH04)
            bins mbinit_repairclk_to_pattern_trans     = (ENC_MBINIT_REPAIRCLK => ENC_MBINIT_REPAIRCLK_PAT_GEN);
            // ---MBINIT.REPAIRVAL (TX-PATH07)
            bins mbinit_repairval_to_pattern_trans     = (ENC_MBINIT_REPAIRVAL => ENC_MBINIT_REPAIRVAL_PAT_GEN);

            // ---MBINIT.REVERSALMB (TX-PATH11, TX-PATH12)
            bins mbinit_reversal_pat_to_apply_trans    = (ENC_MBINIT_REVERSAL_PER_LANE => ENC_MBINIT_REVERSAL_APPLY);
            bins mbinit_reversal_apply_to_pat_trans    = (ENC_MBINIT_REVERSAL_APPLY => ENC_MBINIT_REVERSAL_PER_LANE);

            // ---MBINIT.REPAIRMB (TX-PATH15 .. TX-PATH22)
            bins mbinit_repairmb_to_pat_trans          = (ENC_MBINIT_REPAIRMB => ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_pat_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_TX_EYE_PAT_GEN);
            bins mbinit_repairmb_apply_to_err_trans    = (ENC_MBINIT_REPAIRMB_APPLY_DEGRADE => ENC_TRAINERROR);

            // ---MBTRAIN.VALVREF (TX-PATH24)
            bins mbtrain_valvref_to_rx_pat_trans       = (ENC_MBTRAIN_VALVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.DATAVREF (TX-PATH26, TX-PATH27)
            bins mbtrain_datavref_to_rx_pat_trans      = (ENC_MBTRAIN_DATAVREF => ENC_RX_EYE_LFSR_CLEAR => ENC_RX_EYE_PAT_GEN);

            // ---MBTRAIN.SPEEDIDLE entries (TX-PATH29)
            bins datavref_to_speedidle_trans           = (ENC_MBTRAIN_DATAVREF => ENC_MBTRAIN_SPEEDIDLE);
            bins l1_to_speedidle_trans                 = (ENC_L1 => ENC_MBTRAIN_SPEEDIDLE);
            bins linkspeed_to_speedidle_trans          = (ENC_MBTRAIN_LINKSPEED => ENC_MBTRAIN_SPEEDIDLE);
            bins phyretrain_to_speedidle_trans         = (ENC_PHYRETRAIN => ENC_MBTRAIN_SPEEDIDLE);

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
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN} &&
                                       binsof(cp_tx_done.transition);
            ignore_bins non_repairclk = !binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRCLK_PAT_GEN};
        }

        //------ MBINIT.REPAIRVAL (TX-PATH07, TX-PATH08) ------
        cross_mbinit_repairval: cross cp_states, cp_halfrate, cp_tx_done {
            bins transmitted_pattern = binsof(cp_states.required_states) intersect {ENC_MBINIT_REPAIRVAL_PAT_GEN} &&
                                       binsof(cp_tx_done.transition);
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

        cross_mbinit_repairmb_pat: cross cp_transitions, cp_map_e, cp_halfrate, cp_tx_done {
            bins post_degrade_pat_done = binsof(cp_transitions.mbinit_repairmb_apply_to_pat_trans) && binsof(cp_tx_done.transition)&& binsof(cp_map_e.other);
            ignore_bins non_repairmb_pat = !binsof(cp_transitions.mbinit_repairmb_apply_to_pat_trans);
        }

        //------ MBTRAIN.VALVREF (TX-PATH24) ------
        cross_mbtrain_valvref: cross cp_transitions, cp_tx_done {
            bins valvref_pat_done = binsof(cp_transitions.mbtrain_valvref_to_rx_pat_trans) && binsof(cp_tx_done.transition);
            ignore_bins non_valvref = !binsof(cp_transitions.mbtrain_valvref_to_rx_pat_trans);
        }

        //------ MBTRAIN.DATAVREF (TX-PATH27) ------
        cross_mbtrain_datavref: cross cp_transitions, cp_tx_done {
            bins datavref_pat_done = binsof(cp_transitions.mbtrain_datavref_to_rx_pat_trans) && binsof(cp_tx_done.transition);
            ignore_bins non_datavref = !binsof(cp_transitions.mbtrain_datavref_to_rx_pat_trans);
        }

        //------ MBTRAIN.VALTRAINCENTER (TX-PATH32) ------
        cross_mbtrain_valtraincenter: cross cp_transitions, cp_tx_done {
            bins valtraincenter_pat_done = (binsof(cp_transitions.valtraincenter_to_tx_pat_seq_trans) || binsof(cp_transitions.valtraincenter_to_tx_pat_direct_trans)) && binsof(cp_tx_done.transition);
            ignore_bins non_valtraincenter = !(binsof(cp_transitions.valtraincenter_to_tx_pat_seq_trans) || binsof(cp_transitions.valtraincenter_to_tx_pat_direct_trans));
        }

        //------ MBTRAIN.VALTRAINVREF (TX-PATH33) ------
        cross_mbtrain_valtrainvref: cross cp_transitions, cp_tx_done {
            bins valtrainvref_pat_done = (binsof(cp_transitions.valtrainvref_to_rx_pat_seq_trans) || binsof(cp_transitions.valtrainvref_to_rx_pat_direct_trans)) && binsof(cp_tx_done.transition);
            ignore_bins non_valtrainvref = !(binsof(cp_transitions.valtrainvref_to_rx_pat_seq_trans) || binsof(cp_transitions.valtrainvref_to_rx_pat_direct_trans));
        }

        //------ MBTRAIN.DATATRAINCENTER1 / DATATRAINVREF / DATATRAINCENTER2 (TX-PATH35) ------
        cross_mbtrain_datatrain: cross cp_transitions, cp_tx_done {
            bins datatrainc1_pat_done = binsof(cp_transitions.dtc1_to_tx_pat_trans) && binsof(cp_tx_done.transition);
            bins datatrainc2_pat_done = binsof(cp_transitions.dtc2_to_tx_pat_trans) && binsof(cp_tx_done.transition);
            bins datatrainvref_pat_done = binsof(cp_transitions.datatrainvref_to_rx_pat_trans) && binsof(cp_tx_done.transition);
            ignore_bins non_datatrain = !(binsof(cp_transitions.dtc1_to_tx_pat_trans) ||binsof(cp_transitions.dtc2_to_tx_pat_trans) || binsof(cp_transitions.datatrainvref_to_rx_pat_trans));
        }

        //------ MBTRAIN.LINKSPEED (TX-PATH38) ------
        cross_mbtrain_linkspeed: cross cp_transitions, cp_tx_done {
            bins linkspeed_pat_done = binsof(cp_transitions.linkspeed_to_tx_pat_trans) && binsof(cp_tx_done.transition);
            ignore_bins non_linkspeed = !binsof(cp_transitions.linkspeed_to_tx_pat_trans);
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

    virtual function void write_ltsm(ltsm_seq_item t);
        state_encodings = t.i_tx_encoding;
        map_encodings   = t.i_lane_map_code;
        half_rate_e     = t.i_halfrate;
        m_tx_done       = t.o_tx_done;
        ltsm_cvg.sample();
    endfunction
    
endclass