# ==============================================================================
# Clean Debug Simulation Script (sim/run_debug.do)
# Runs debug_test with coverage & SVA disabled for clean scoreboard debugging.
# ==============================================================================
quit -sim

if {![file exists work]} {
    vlib work
}

# Set the UVM test to run
set test_name "debug_test"

# Save transcript log for this test
file mkdir ../logs
transcript file "../logs/${test_name}.log"

# Full compile with -mfcu
vlog -sv -mfcu -f run.f

# Launch simulation with covergroups completely disabled (-nocvg)
# (-assertdebug kept only so wave.do's atv command doesn't error; assertions are disabled below)
vsim -nocvg -assertdebug -voptargs="+acc" work.top +UVM_TESTNAME=$test_name +UVM_VERBOSITY=UVM_MEDIUM

# Disable all SVA assertions so only sequence / monitor / scoreboard logs appear
assertion enable -off -r /*

# Load organized waveforms
do wave.do

# Run until UVM objections drop
run -all

# Close test log file and restore default transcript
transcript file "transcript"
echo "  LOG  : ../logs/${test_name}.log"
