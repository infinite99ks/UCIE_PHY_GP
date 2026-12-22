# Bugs Discovered

## BUG #1

* **Test case:** `sb_bringup_vseq` (`test1`); RX side is fine (`rx_init_done` asserts after two 64-bit bursts hit `pattern_cnt >= 127`)
* **Bug & cause:** In `ucie_sb_tx_path.sv` with `I_CLK_PHASE_PS = 0` (`clkgen.sv` / `top.sv`), aligned 8:1 rising edges make `i_s_clk` lag `IDLE -> CYCLING` by 1 cycle, so `posedge i_clk` only samples `ui_counter` = `6, 14, 22, ..., 94` (wrapping to `6`), misses `95`, stays stuck in `CYCLING`, and times out `wait_ready(1000)`
* **Workaround:** Set `I_CLK_PHASE_PS = 625` in `top.sv` (`posedge i_clk` on `negedge i_800MHz_clk`), shifting samples to `7, 15, ..., 95` so `CYCLING -> EXTRA_ITERS -> DONE` (`o_sb_ready = 1`) completes within the 1000-cycle timeout
* **Why the other team's env passed:** Their clocks (`#16ns` and `#2`) had a half-cycle phase offset (`posedge clk` on `negedge clk_800MHz`, matching `625 ps` at 800 MHz), shifting samples to `7, 15, ..., 95` and hiding the bug[cite: 10, 11]
