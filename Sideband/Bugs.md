# Bugs Discovered

## BUG #1

* **Test case:** `sb_bringup_vseq` (`test1`); RX side is fine (`rx_init_done` asserts after two 64-bit bursts hit `pattern_cnt >= 127`)
* **Bug & cause:** In `ucie_sb_tx_path.sv` with `I_CLK_PHASE_PS = 0` (`clkgen.sv` / `top.sv`), aligned 8:1 rising edges make `i_s_clk` lag `IDLE -> CYCLING` by 1 cycle, so `posedge i_clk` only samples `ui_counter` = `6, 14, 22, ..., 94` (wrapping to `6`), misses `95`, stays stuck in `CYCLING`, and times out `wait_ready(1000)`
* **Workaround:** Set `I_CLK_PHASE_PS = 625` in `top.sv` (`posedge i_clk` on `negedge i_800MHz_clk`), shifting samples to `7, 15, ..., 95` so `CYCLING -> EXTRA_ITERS -> DONE` (`o_sb_ready = 1`) completes within the 1000-cycle timeout
* **Why the other team's env passed:** Their clocks (`#16ns` and `#2`) had a half-cycle phase offset (`posedge clk` on `negedge clk_800MHz`, matching `625 ps` at 800 MHz), shifting samples to `7, 15, ..., 95` and hiding the bug[cite: 10, 11]

## BUG #2

* **Test case:** `SBI_2_REP128` in `test_sbinit` (`sbinit_vseq`, `3876.25 ns – 4756.25 ns`); drives 64 valid alternating bits, a 32-UI low gap, then 63 valid alternating bits followed by a repeated `1` at sample #128 (`SEND_63_REP`)
* **Bug & cause:** In `ucie_sb_rx_path.sv` (lines 34–46), when sample #128 repeats `r_prev_data`, the `else` branch schedules `pattern_cnt <= '0` (non-blocking), while `if (pattern_cnt >= 127)` in the same `always_ff` block still evaluates the pre-NBA value `127` and falsely latches `r_detected_flag <= 1'b1` (`rx_init_done = 1`). `ucie_sb_tx_path` then enters `EXTRA_ITERS`, counts 4 extra bursts (`iter_counter` `1 -> 4`), and falsely asserts `o_sb_ready = 1` at `4651.25 ns`, firing `a_Property_SBI_2` (and cascading into `a_Property_SBI_3` with `0` valid detections). Additionally, lines 48–51 attempt to clear `r_detected_flag` when `i_sb_init_start == 0`, but `ucie_sideband_demux.sv` gates `sb_init_rx_clk` to `0`, so that `else` branch never receives a clock edge
* **Status & RTL fix:** RTL is frozen (kept as a known failure in `SBI_2_REP128`; waveform window `3870 ns – 4700 ns`). Fix: move `if (pattern_cnt == 127) r_detected_flag <= 1'b1;` inside the `if (i_rx_sb_data != r_prev_data)` branch

## BUG #3

* **Test case:** `SBI_4` in `test_sbinit` (`sbinit_vseq`, `6706.25 ns – 8606.25 ns`); partner silent (`i_rx_sb_clk = 0`), two `i_timer_1ms` pulses toggling the 1 ms ON / 1 ms OFF phases while TX is in `CYCLING`
* **Bug & cause:** In `ucie_sb_tx_path.sv` (lines 127–168), when `timer_1ms_sync` toggles `r_1ms_active` `1 -> 0` mid-burst (`7381.25 ns`), `w_pattern_running` drops immediately instead of finishing the active 64+32 UI iteration, cutting the burst off at `ui_counter = 24` and firing `a_Property_SBI1_tx_64_on_32_off` at `7382.5 ns`. Because line 139 only resets `ui_counter <= 0` in `IDLE`/`DONE`, `ui_counter` stays frozen at `24` throughout the OFF phase; when the second `i_timer_1ms` pulse re-enables TX (`8012.5 ns`), it resumes from `ui_counter = 24 -> 63` (a truncated 40-UI stub), firing `a_Property_SBI_10` at `8012.5 ns` and `a_Property_SBI1_tx_64_on_32_off` at `8062.5 ns`. Furthermore, `w_gen_clk` gates with `r_1ms_active` (`i_clk` domain, line 162) while `w_pattern_running` uses `r_1ms_active_serdes` (`i_s_clk` domain, line 128), causing a 1-UI clock/data misalignment at the cutoff
* **Status & RTL fix:** RTL is frozen (kept as a known failure in `SBI_4`; waveform windows `7340 ns – 7420 ns` and `7990 ns – 8100 ns`). Fix: gate the ON-to-OFF transition on `ui_counter == 95` (or reset `ui_counter <= 0` when `!r_1ms_active_serdes`) and use `r_1ms_active_serdes` consistently for `w_gen_clk`