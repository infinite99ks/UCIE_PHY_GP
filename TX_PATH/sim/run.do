# ==============================================================================
# Single-Test Simulation & Coverage Script (sim/run.do)
# ==============================================================================
quit -sim

if {![file exists work]} {
    vlib work
}

# Set the UVM test to run
set test_name "test1"

# Incremental compile (only recompiles modified files)
vlog -incr -cover sbceft -sv -f run.f

# Launch simulation
vsim -coverage -voptargs=+acc work.top +UVM_TESTNAME=$test_name +UVM_VERBOSITY=UVM_MEDIUM

# Load organized waveforms
do wave.do

# Run until UVM objections drop
run -all

# Apply exclusions, save UCDB, and generate TXT + HTML coverage reports
# (keeps simulation & waveforms open)
set cov_ucdb          "cov_${test_name}.ucdb"
set cov_report_prefix "${test_name}"
set cov_use_viewcov   0
do coverage.do
