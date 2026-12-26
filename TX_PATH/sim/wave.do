# ==============================================================================
# UCIE TX_PATH Organized Waveform Setup (sim/wave.do)
# ==============================================================================
onerror {resume}
quietly WaveActivateNextPane {} 0

# --- 1) Clocks & Reset ---
add wave -noupdate -expand -group {Clocks & Reset} /top/clk_2g
add wave -noupdate -expand -group {Clocks & Reset} /top/clk_ref
add wave -noupdate -expand -group {Clocks & Reset} /top/dclk
add wave -noupdate -expand -group {Clocks & Reset} /top/clk_l
add wave -noupdate -expand -group {Clocks & Reset} /top/ltsm_if/reset

# --- 2) LTSM Interface (with Symbolic Enum State Names) ---
# add wave -noupdate -expand -group {LTSM Interface}               /top/Tx_Wrapper/dut/my_tx_assertions/tx_enc
# add wave -noupdate -expand -group {LTSM Interface}               /top/Tx_Wrapper/dut/my_tx_assertions/parent_main_state
# add wave -noupdate -expand -group {LTSM Interface}               /top/Tx_Wrapper/dut/my_tx_assertions/map_code
add wave -noupdate -expand -group {LTSM Interface} -radix hex    /top/ltsm_if/i_tx_encoding
add wave -noupdate -expand -group {LTSM Interface} -radix binary /top/ltsm_if/i_lane_map_code
add wave -noupdate -expand -group {LTSM Interface}               /top/ltsm_if/i_halfrate
add wave -noupdate -expand -group {LTSM Interface}               /top/ltsm_if/o_tx_done

# --- 3) Link Interface (TX Physical Outputs) ---
add wave -noupdate -expand -group {Link Interface (TX Out)}            /top/link_if/o_clk_p
add wave -noupdate -expand -group {Link Interface (TX Out)}            /top/link_if/o_clk_n
add wave -noupdate -expand -group {Link Interface (TX Out)}            /top/link_if/o_track
add wave -noupdate -expand -group {Link Interface (TX Out)}            /top/link_if/o_valid
add wave -noupdate -expand -group {Link Interface (TX Out)} -radix hex /top/link_if/o_data_out
add wave -noupdate -expand -group {Link Interface (TX Out)}            /top/link_if/o_tx_done

# --- 4) RDI Interface (ACTIVE Mode) ---
add wave -noupdate -expand -group {RDI Interface}            /top/rdi_if/i_lp_irdy
add wave -noupdate -expand -group {RDI Interface}            /top/rdi_if/i_lp_valid
add wave -noupdate -expand -group {RDI Interface}            /top/rdi_if/o_pl_trdy
add wave -noupdate -expand -group {RDI Interface} -radix hex /top/rdi_if/i_lp_data

# --- 5) DUT Internal Debug (collapsed by default) ---
add wave -noupdate -group {DUT Internal} -radix binary /top/Tx_Wrapper/dut/pattern_type
add wave -noupdate -group {DUT Internal} -radix binary /top/Tx_Wrapper/dut/pattern_type_sync
add wave -noupdate -group {DUT Internal}               /top/Tx_Wrapper/dut/no_data
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/enable_lfsr
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/enable_lanes
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/w_en
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/rd_en
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/empty
add wave -noupdate -group {DUT Internal} -radix hex    /top/Tx_Wrapper/dut/full
add wave -noupdate -group {DUT Internal}               /top/Tx_Wrapper/dut/sel_reverse

# --- 6) SVA Assertions (explicit paths required in Questa; wildcards only match signals) ---
view assertions
atv log -asserts -enable /top/Tx_Wrapper/dut/my_tx_assertions/*

set sva_base "/top/Tx_Wrapper/dut/my_tx_assertions"

foreach a {
    asrt_shared_clkn_hr asrt_shared_clkn_qr asrt_shared_track
    asrt_shared_clk_start asrt_shared_clk_start_qr
    asrt_shared_fwd_clk_hr asrt_shared_fwd_clk_qr
    asrt_repairclk_startup asrt_repairclk_pat asrt_repairclk_128_itr asrt_repairclk_tx_done
    asrt_repairclk_startup_qr asrt_repairclk_pat_qr asrt_repairclk_128_itr_qr asrt_repairclk_tx_done_qr
    asrt_repairval_startup asrt_repairval_1_itr asrt_repairval_128_itr asrt_repairval_tx_done
    asrt_laneid_startup asrt_laneid_val_framing asrt_laneid_tx_done asrt_laneid_lfsr_bypass
    asrt_lfsr_startup asrt_lfsr_val_framing asrt_lfsr_tx_done asrt_lfsr_pat_enable
    asrt_repairclk_tx_done_lclk asrt_repairclk_tx_done_qr_lclk
    asrt_repairval_tx_done_lclk asrt_laneid_tx_done_lclk asrt_lfsr_tx_done_lclk
} {
    add wave -noupdate -group {SVA Pattern Checks} ${sva_base}/${a}
}

foreach a {
    asrt_lanes_all_tristate asrt_lanes_all_held_low
    asrt_repairclk_data_val_z asrt_repairval_idle_lanes asrt_repairval_no_action
    asrt_reversal_track_low asrt_reversal_no_act_ctrl asrt_reversal_no_act_data
    asrt_repairmb_0_7_degrade_z asrt_repairmb_8_15_degrade_z
    asrt_repairmb_0_3_degrade_z asrt_repairmb_4_7_degrade_z
    asrt_repairmb_track_low asrt_repairmb_no_act_ctrl asrt_repairmb_no_act_data
    asrt_valvref_data_trk_low asrt_valvref_no_action
    asrt_rxclkcal_data_val_low
    asrt_valtrain_data_trk_low asrt_valtrain_no_action
    asrt_mbtrain_track_low asrt_mbtrain_no_eye_ctrl asrt_mbtrain_no_eye_data
    asrt_phyretrain_act_data asrt_phyretrain_ctrl_low
} {
    add wave -noupdate -group {SVA Output Lanes} ${sva_base}/${a}
}

# Display short leaf names instead of full hierarchy paths
configure wave -signalnamewidth 1
configure wave -namecolwidth 240
configure wave -valuecolwidth 200
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
WaveRestoreZoom {0 ps} {100 ns}
update