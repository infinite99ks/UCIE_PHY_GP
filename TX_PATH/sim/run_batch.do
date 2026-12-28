# ==============================================================================
# No-GUI (Batch) Single-Test Simulation & Coverage Script (sim/run_batch.do)
# Run from sim/ terminal:
#   vsim -c -do run_batch.do
#   
#   Single test with log
#   vsim -c -l run.log -do run_batch.do
# ==============================================================================
if {![file exists work]} {
    vlib work
}

# Set the UVM test to run
set test_name "normal_flow_test"

# Randomization seed (defaults to simulator default 0; pass a number or "random", e.g. `do run_batch.do random` or `do run_batch.do 12345`)
if {[info exists 1] && $1 ne ""} {
    set seed $1
} else {
    set seed 0
}

# Full compile with -mfcu (DUT-only code coverage enabled in vsim/vopt)
vlog -sv -mfcu -f run.f

# Launch simulation in command-line mode (no wave.do)
vsim -c -sv_seed $seed -coverage -voptargs="+acc +cover=sbceft+/top/Tx_Wrapper/dut." work.top +UVM_TESTNAME=$test_name +UVM_VERBOSITY=UVM_MEDIUM

# Prevent UVM $finish from aborting before coverage.do runs
onfinish stop

# Run until UVM objections drop
run -all

# Apply exclusions, save UCDB, and generate TXT + HTML coverage reports
set cov_dir           "../covReport"
set cov_ucdb          "${cov_dir}/cov_${test_name}.ucdb"
set cov_report_prefix "${test_name}"
set cov_use_viewcov   0
do coverage.do

# Exit batch simulator cleanly
quit -f
