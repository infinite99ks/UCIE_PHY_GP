# Changelog

## Omar Hegab (`9/12/2026`: `~12AM` til commit time.)

- I imported the sunburst template, I retrofitted the files that were already in the environment.
- I also labelled the bits of code that are supposed to be altered in the suburst template.
- I fitted the BFMs into the dut_if.svh template in the sunburst document (needs checking).
- I deleted the sideband_pkg and put everything inside the tb_pkg.sv.
- You can consider the environment at least put in place, there are lots and lots of stuff that are still pending changes.
- The base sunburst document should be adapted into the vseq_base_seq one we got, or the other way around, or it should be gotten rid of altogether.
- I won't consider this a whole lot of things done, but this should get the ball rolling.

## Ziad Mostafa (`11/12/2026`: `5PM` til commit time)

- I deleted the tx agent and rx agent folders and added tx_rx agent folder.
- The new folder has one parametrized tx_rx agent, this agent can be for tx or rx depending on parameters.
- I added a sample() task to both tx and rx bfms to use in tx_rx monitor

## Omar Hegab (`15/12/2026`: `3AM` til commit time.)

- I implemented the phylink_agent alongside the phylink's own sequence item as well as the driver.
- I also built the bits sender within the sequence item.
- Added the needed constraints for the seq item, made them soft so that we can override them when we .randomize().
- There was a certain enum I needed, I added it to the pkg.
- Will review again to check for any typos.

## Jomana Mohsen (`15/12/2026`: `10:30AM` til commit time)

- I set up the Sideband testbench top and clocks in `CYCLE.sv`, `clkgen.sv`, and `top.sv`.
- I moved the clocking blocks above the tasks in `tx_bfm.sv` and `rx_bfm.sv`.
- The clocking blocks in `phylink_bfm.sv` and `ltsm_bfm.sv` still need to be checked.
- I fixed the sequencer type names in `sb_virtual_sequencer.svh` and `sb_base_vseq.svh`.
- I fixed the include paths and order in `tb_pkg.sv`.
- I added `ltsm_seq_item.svh` and updated `tb_sequencer.svh` to use it. I still need to finish the sequence item's remaining template methods.
- I wrote the normal SBINIT bring-up sequence in `sequences/sb_bringup_vseq.svh`.
- I still need to finish the LTSM agent and driver, connect the environment, and update the bring-up test. Compilation and simulation are pending.

## Omar Hegab (`18/12/2026`: `6AM` til commit time)

- A brief session, fixed some code in the agent.
- Added the message catalogue alongside a generator for it, the README can be found within messages_gen. The messages are derived from the enc_dec RTL file and cross-checked with the reference. Should be fine for the most part.
- Will type some helpers in vseq_base for my phylink agent so that I can start typing the base sequence (later today).

## Jomana Mohsen (`18/12/2026`: `9AM` til commit time)

- I implemented the basic LTSM driver, agent and monitor and updated ltsm_seq_item.svh with the fields needed by the monitor.
- I connected the LTSM and PHYLink sequencers to the virtual sequencer in env.svh.
- I temporarily commented out the unfinished scoreboard, coverage and unused template includes in tb_pkg.sv.
- I updated test1.svh to run the SBINIT bring-up sequence.

Needs to be checked:
There is a potential RTL timing issue with the transition to EXTRA_ITERS. If the bring-up simulation gets stuck waiting for o_sb_ready, we should inspect that transition.

## Ziad Mostafa (`18/12/2026`: `4PM` til commit time)

- I removed unecessary fork from tx_rx driver that handles reset even
though it is already handled.
- I added clocking blocks for o_tx_sb_clk and i_rx_sb_clk in phylink bfm.
- I implemented phylink_monitor and it sends three phylink_seq_items through three different analysis ports.
- I connected the three analysis ports in phylink_agent.
- I added o_cur_msg_done member and unpack_bit() method to phylink_seq_item.

Needs to be done: unpack_bit() assumes ideal uncorrupted bit stream, which is not true in some test cases, so I still need to modify it.

## Omar Hegab (`20/12/2026`: `2:30PM` til commit time)

- Built the ing_base_vseq class, alongside all the needed helper functions.
- Now we can build sequences as far as I know for the ingress path.
- Up next is the scoreboard for the ingress path, followed by the sequences and the SVAs.

## Jomana Mohsen (`21/12/2026`: `Unkown hour` til commit time)

- Added `wait_ready` with timeout support.
- Updated `ltsm_agt` (`ltsm_seq_item.svh`, `tb_driver.svh`, `tb_monitor.svh`, `tb_agent.svh`, `tb_sequencer.svh`).
- Updated `sequences/sb_bringup_vseq.svh` to have `WAIT_READY` (1000 cycles).
- Ran `test1` in QuestaSim and investigating an error.

## Jomana Mohsen (`21/12/2026`: `4PM` til commit time)

- Ran simulation on `test1` (`sb_bringup_vseq`), found Bug #1, modified (`I_CLK_PHASE_PS = 625`) in `Sideband/uvm/top.sv` so SBINIT exits `CYCLING` (see `bug.md`).

## Omar Hegab (`21/12/2026`: `9PM` til `2:36AM`)

- Added `CAT_DEC` (catalogue decode) and `CAT_IS_REQ` to the generator and regenerated `catalogue_gen.svh`.
- Added `sent_ap` analysis port to `phylink_driver.svh` (published a deep copy of each sent item) and connected it through `phylink_agent.svh`.
- Replaced template `sb_predictor.svh` with `ing_predictor.svh` (bit-level 64-bit slicer, `WAIT-HDR`/`WAIT-DATA` pairing, ID filter, catalogue lookup, parity check, `exp_tx_ap`/`exp_rx_ap`, and read-only `ltsm_vif` for live `i_sb_init_start` gating and async `i_reset` flush).
- Still using `rx_stub` until `delivered_msg`/`tx_rx_item`/`side_e` are pushed by Egress.
- Hopefully by tomorrow I would be done with the scoreboard (comparator and all), followed by the sequences and coverage/SVAs.
- And I'd obviously check all that was done today to avoid any issues.

## Ziad Mostafa (`21/12/2026`: `5PM` til commit time)

- I added phylink_burst_item sequence item and put unpack_bit() in it.
- I corrected errors in phylink monitor and made it completely functional.
- I made the phylink agent only use two analysis ports instead of three.
- I made SVA checks for o_sb_cur_msg_done in phylink bfm.
- I added i_sb_init_start as an input signal to phylink_bfm, as phylink_monitor needs it
 to correctly drive pattern_flag bit in phylink_burst_item.

## Omar Hegab (`22/12/2026`: `12:00 PM` til `12:30 PM`)

- Fixed the merge conflicts that happened with the last commit.

## Omar Hegab (`22/12/2026`: `12:30PM` til `1:45 PM`)

- Fixed some minor issues in the phylink agent.
- Fixed some minor issues in the Ingress path predictor.
- Implemented the Ingress path comparator, currently has stubs for the RX sequence item, will be changed once Egress provides it.

## Ziad Mostafa (`22/12/2026`: `4PM` til commit time)

- I added delivered_msg sequence item and solved a minor bug in tx_bfm and rx_bfm.

## Omar Hegab (`22/12/2026`: `7PM` til commit time)

- Fixed some typos in `delivered_msg`, and replaced the stubs in the Ingress path scoreboard.
- `side_e` still remains for Egress, so the code won't compile for now at least.
- Now ready for sequences, coverage and SVAs.

## Ziad Mostafa (`22/12/2026`: `5PM` til commit time)

- Added side_e enum to tb_pkg.
- Fixed some bugs in delivered_msg.
- Fixed some SVA check in phylink_bfm and added uvm macros to the bfm to use `uvm_error.
- Added SVA checks on o_sb_*_done in tx and rx bfms.

## Jomana Mohsen (`23/12/2026`: `2AM` till `9:45AM`)

### LTSM BFM & Driver

- Added `wait_cycles` in `ltsm_bfm` and added a corresponding case in the LTSM driver.
- Added `NONE` (`0`) as the default enum value so monitor items initialize safely and uninitialized driver items are caught instead of accidentally triggering `RESET`.

### Virtual Sequences

- **`sb_base_vseq.svh`**: Added shared `send_ltsm()` (with `wait_cycles` as an optional last argument).
- **`sb_bringup_vseq.svh`**: Removed duplicate `send_ltsm()`.
- **`sbinit_vseq.svh`**: Added SBINIT virtual sequence extending `sb_base_vseq` using enums and helper functions.

### SBINIT Test & SVA Integration

- Added `uvm/test_sbinit.svh` and `uvm/sbinit_sva.sv` covering **`SBI_1`**, **`SBI_10`**, **`SBI_2`**, **`SBI_3`**, **`SBI_4`**, the idle half of **`SBI_5`**, and **`DF_10`** *(remaining SBINIT sequences and checkers will be completed once `tx_rx` is ready)*.
- Included `sbinit_sva.sv` in `tb_pkg.sv` and instantiated `sbinit_sva` in `top.sv`.
- `tb_pkg.sv` doesn't run unless stub is used (Needs fixing).

### Bugs Found

- **Bug #2** and **Bug #3** (Check `Bugs.md`).

## Omar Hegab (`23/12/2026`: `4:30PM` till `7:00PM`)

- Fixed some minor bugs in `ing_predictor.svh` and changed the null `ltsm_vif` check in `run_phase` to `uvm_fatal`
- Made a dedicated `scoreboards` folder.
- Made a dedicated folder for ingress sequences: `sequences/Ingress/`
- Implemented `sequences/Ingress/ing_01_vseq.svh` (all 104 header-only messages in random order + the 2 directed `MsgInfo = 16'hFFFF` stall variants for `LinkMgmt.RDI.Rsp.Active` and `MBTRAIN.LINKSPEED done resp`, 32-UI gap, 50-cycle i_clk drain).
- Implemented `sequences/Ingress/ing_02_vseq.svh` (all 8 data messages with all-0, all-1 on defined bits via `CAT_*_MASK`, walking 1-across defined info and data bits, plus 10 random values each, 32-UI gaps, 50-cycle `i_clk` drain).
- Will continue the remaining sequences later in the day.

## Omar Hegab (`23/12/2026`: `11:30PM` till `4:00AM`)

- Did about 10 sequences, only 9 left.
- All that remains (for me at least) apart from the 9 sequences are the coverage bins, and the SVAs.

## Omar Hegab (`24/12/2026` : `5:00PM` till commit time)

- Did the rest of the sequences.
- Only coverage and SVAs remain for me atm and wiring the test.

## Ziad Mostafa (`24/12/2026`: `2PM` till 5:30PM)

- Added tx_rx item and added it to tb_pkg.
- Added handshake_e enum to tb_pkg.
- Added delay as an extra argument to drive_bits in tx and rx bfms.

## Jomana Mohsen (`24/12/2026`: `6:00PM` till `7:40PM`)

- Found a new RTL bug (**Bug #3** — `pattern_cnt` and `r_detected_flag` stay stuck when `i_sb_init_start == 0` because `ucie_sideband_demux.sv` gates `sb_init_rx_clk` to `0`); renumbered the previous `SBI_4` bug to **Bug #4** in `Bugs.md`.
- Added the `SBI_2_DEAD_CODE` case to `test_sbinit.svh`.
- Updated `Sideband_Verification_Plan.xlsx` (`SBI_2` row) to cover the `SBI_2_DEAD_CODE`.
- Will complete the remaining SBINIT sequences later.

## Omar Hegab (`24/12/2026`: `11:00PM` till `11:20PM`)

- Moved the tests and SVAs to dedicated directories for better organization and accomated for that in the pkg file.

## Omar Hegab (`25/12/2026`: `11:20PM` till `3:00AM`)

- Wired `tx_agt`, `rx_agt` (with `uvm_resource_db` `vif` lookup), and `ing_scoreboard` (including `ltsm_vif`, `act_tx_ap`, `act_rx_ap`) in `env.svh.
- Added `test_ing.svh` that includes a small base class for test initiation and `test_ing` itself launching all 19 Ingress sequences.
- Added all the Ingress assertions to `ing_sva.sv` and instantiated it in `top.sv`.
- Updated `tb_pkg.sv` includes for the Ingress scoreborads, all my sequences, alongside `ing_sva.sv` and `test_ing.svh`.
- What remains for me is to do `ing_cover`.
- I removed some unneeded template files (namely scoreboard stuff and seq_item), if anyone of you needed them, you can find them in [here](https://github.com/paradigm-works/uvmtb_template/tree/main).

## Ziad Mostafa (`24/12/2026`: `6:30PM` til 5:30AM)

- Made tx_rx monitor sample inputs besides outputs and sends them to egress scoreboard.
- Added CAT_ENC to catalogue_gen.svh (P.S if someone runs the python script again the
added enum will disappear so don't do it).
- Added egress scoreboard and included it in tb_pkg, but it's commented out in tb_pkg for now.

## Omar Hegab (`25/12/2026`: `8:30PM` til `2:00AM`)

- Implemented `ing_cover.svh` with 18 covergroups covering all 19 Ingress scenarios.
- Hooked `ing_cover` into `tb_pkg.sv` and `env.svh`.
- All Ingress coding is now complete, all that remains is actually running all of this and documenting the bugs.

## Ziad Mostafa (`26/12/2026`: `4:30PM` til `4:30AM`)

- I updated exl sheet to renumber egress test cases from EGR_01 to EGR_12.
- Implemented test_egr.svh and egr_base_vseq.svh.
- Connected egress scoreboard through env.svh and tb_pkg.sv.
- Implemented 4 egress test cases.
Need to do: implement the remaining test cases and SVA and coverage.

## Jomana Mohsen (`28/12/2026`: `4:00AM` till `11:00AM`)

- Fixed `env.svh` (`egr_scoreboard`, `output_ap`/`input_ap`) and `tb_pkg.sv` (`tests/` include paths).
- Added async reset auto-flush to `scoreboards/Ingress/ing_scoreboard.svh`.
- Added `SBI_5` Case 1 (reset) & Case 3 (msg idle) in `svas/sbinit_sva.sv` (+ `o_sb_cur_msg_done` in `top.sv`).
- Added `svas/ing_cdc_sva.sv` (`deser_cdc_sva`, `fifo_gray_sva`) and bound both in `top.sv`.
- Added the following sequences and tests:
  - `sequences/Ingress/ing_clk_vseq.svh` & `tests/test_ing_clk.svh` (`test_ing_12`, `test_ing_13`)
  - `sequences/SBINIT/` (`sbinit_training_vseq.svh`, `sbi5_msg_vseq.svh`, `df1_mode_switch_vseq.svh`, `sbi6_out_of_reset_vseq.svh`, `sbi7_done_exchange_vseq.svh`)
  - `tests/test_sbinit_msg.svh` (`test_sbinit_msg`)
- All new tests passed with no errors.
- **Will finish IE sequences + coverage after taking a well-deserved rest following my shift in the Sideband mines.**

## Jomana Mohsen (28/12/2026: 9:00PM till 10:30PM)

-Created folder `sequences/IngressEgress` for IE sequences and `tests/test_ie.svh` for IE tests
- Added IE_01 and ran it. 0 errors

## Jomana Mohsen (`29/12/2026`: `3:00AM` till `10:20AM`)

- Added `IE_02`, `IE_03`, `IE_04`, and `IE_05` (`sequences/IngressEgress/` + `tests/test_ie.svh`).
- Found **BUG #5** and **BUG #6** (caught by `IE_02` and `IE_03`, documented in `Bugs.md`).
- Added optional delay knobs (`out_min_delay` / `out_max_delay`, default `0..10`) in `ie_base_vseq.svh` and set `20..25` in `test_ie_05` so `IE_05` isolates `phase_ps` & `±1000 ppm` from BUG #5.
- Added optional `phase_ps = 0` and `ppm = 0` fields to `sequences/sb_bringup_vseq.svh` (forwarded to `send_pattern()`) so `IE_05` doesn't latch `(0, 0)` on bring-up.
- Fixed `MINIMUM_GAP` constraint in `agents/tx_rx_agent/tx_rx_item.svh` (`gap == 0` -> `gap == 2`) so `o_sb_tx_done`/`o_sb_rx_done` can deassert cleanly between back-to-back requests (resolved 63 `tx_bfm`/`rx_bfm` `assert_2` errors in `IE_03` Case a).
- Fixed mid-packet reset race in `scoreboards/Ingress/ing_comparator.svh` (switched `run_phase` to `act_fifo.get` + `exp_fifo.try_get`) so `flush()` doesn't leave a stale pre-reset `exp_tr` behind.
- Added functional covergroups for SBINIT, ING_12/ING_13, and IE_01–IE_05 (`coverage/sbinit_cover.svh`, `coverage/ing_clk_cover.svh`, `coverage/ie_cover.svh`), wired them into tb_pkg.sv, env.svh, top.sv, and tests, and ran the full merged coverage:
  - Functional Coverage (Covergroups):
    - sbinit_cover (23 bins): 100.00%
    - ing_clk_cover (32 bins): 100.00%
    - ie_cover (38 bins): 100.00%
  - Code & Assertion Coverage:
    - dut (ucie_sb_top) code coverage: 87.23% (with 6 / 6 CDC assertions hit)
    - clkgen code coverage: 100.00%
    - SVA assertions hit (37 / 43 = 86.04% total): phylink_bfm 5 / 5, ing_sva 14 / 14, tx_bfm 3 / 4, rx_bfm 3 / 4 (4th is simultaneous req && rsp from egress tests), sbinit_sva 6 / 10 (4 failed are known BUG #2/#3/#4 assertions)
 
 **And finally, I can safely say I am DONE.** 