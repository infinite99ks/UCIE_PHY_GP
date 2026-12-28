# ==============================================================================
# Single-Test Simulation & Coverage Script (sim/run.do)
# ==============================================================================
quit -sim

if {![file exists work]} {
    vlib work
}

# Set the UVM test to run
set test_name "normal_flow_test"

# Randomization seed (defaults to simulator default 0; pass a number or "random", e.g. `do run.do random` or `do run.do 12345`)
if {[info exists 1] && $1 ne ""} {
    set seed $1
} else {
    set seed 0
}

# Save transcript log for this test
file mkdir ../logs
transcript file "../logs/${test_name}.log"

# Full compile with -mfcu (no -cover here; DUT-only code coverage is enabled in vsim/vopt)
vlog -sv -mfcu -f run.f

# Launch simulation with code coverage scoped ONLY to DUT (/top/Tx_Wrapper/dut.) and SVA debug
vsim -sv_seed $seed -assertdebug -coverage -voptargs="+acc +cover=sbceft+/top/Tx_Wrapper/dut." work.top +UVM_TESTNAME=$test_name +UVM_VERBOSITY=UVM_MEDIUM

# Load organized waveforms
do wave.do

# Run until UVM objections drop
run -all

# Apply exclusions, save UCDB, and generate TXT + HTML coverage reports
# (keeps simulation & waveforms open)
set cov_dir           "../covReport"
set cov_ucdb          "${cov_dir}/cov_${test_name}.ucdb"
set cov_report_prefix "${test_name}"
set cov_use_viewcov   0
do coverage.do

# Close test log file and restore default transcript
transcript file "transcript"
echo "  LOG  : ../logs/${test_name}.log"
