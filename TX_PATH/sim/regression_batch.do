# ==============================================================================
# No-GUI (Batch) Multi-Test Regression & Merged Coverage (sim/regression_batch.do)
# Run from sim/ terminal:
#   vsim -c -do regression_batch.do
# 
#   to save the full console transcript to a log file.
#   Full regression with log
#   vsim -c -l regression.log -do regression_batch.do
# ==============================================================================
if {![file exists work]} {
    vlib work
}

# Randomization seed (defaults to simulator default 0; pass a number or "random", e.g. `do regression_batch.do random` or `do regression_batch.do 12345`)
if {[info exists 1] && $1 ne ""} {
    set seed $1
} else {
    set seed 0
}

# 1) Full compile once at start with -mfcu (DUT-only code coverage enabled in vsim/vopt)
vlog -sv -mfcu -f run.f

# 2) List all UVM tests to run and merge into combined coverage
set tests {
    normal_flow_test
    linkspeed2Repair_test
    linkspeed2speedidle_test
    linkspeed2_phy2_speedidle_test
    linkspeed2_phy2_txselfcal_test
    phyretrain2_repair_test
    phyretrain2_L1_test
    sending_flit_non_active_test
}

set cov_dir   "../covReport"
file mkdir $cov_dir
set ucdb_list {}

# 3) Run each test in batch mode and save its individual UCDB
foreach t $tests {
    set ucdb_file "${cov_dir}/cov_${t}.ucdb"
    echo "=== Running test (batch): $t ==="
    vsim -c -sv_seed $seed -coverage -voptargs="+acc +cover=sbceft+/top/Tx_Wrapper/dut." work.top +UVM_TESTNAME=$t +UVM_VERBOSITY=UVM_LOW
    onfinish stop
    coverage save -onexit $ucdb_file
    run -all
    quit -sim
    lappend ucdb_list $ucdb_file
}

# 4) Merge all test UCDBs into one combined database
eval vcover merge ${cov_dir}/merged_cov.ucdb $ucdb_list

# 5) Apply exclusions from cov_exclude.do and generate TXT + HTML reports
set cov_ucdb          "${cov_dir}/merged_cov.ucdb"
set cov_report_prefix "merged"
set cov_use_viewcov   1
do coverage.do

# Exit batch simulator cleanly
quit -f
