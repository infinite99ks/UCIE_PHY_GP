# Clean previous simulation and work library
quit -sim
if {[file exists work]} {
    vdel -all -lib work
}
vlib work

# Compile all files using run.f
vlog -cover sbceft -sv -mfcu -f run.f

# Launch simulation (change +UVM_TESTNAME or +UVM_VERBOSITY as needed)
vsim -coverage -voptargs=+acc work.top +UVM_TESTNAME=test1 +UVM_VERBOSITY=UVM_MEDIUM

# Add top-level and interface waveforms
add wave /top/*
add wave /top/ltsm_if/*
add wave /top/rdi_if/*
add wave /top/link_if/*

# Run until UVM objections drop
run -all
