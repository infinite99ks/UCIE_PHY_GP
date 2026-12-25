# ==============================================================================
# Multi-Test Regression & Merged Coverage Report (sim/regression.do)
# ==============================================================================
quit -sim

if {![file exists work]} {
    vlib work
}

# 1) Incremental compile (only recompiles modified files)
vlog -incr -cover sbceft -sv -f run.f

# 2) List all UVM tests to run and merge into combined coverage
set tests {
    test1
    test2
    active_traffic_test
    illegal_maps_active_test
    sending_flit_non_active_test
}

set ucdb_list {}

# 3) Run each test and save its individual UCDB
foreach t $tests {
    set ucdb_file "cov_${t}.ucdb"
    echo "=== Running test: $t ==="
    vsim -coverage -voptargs=+acc work.top +UVM_TESTNAME=$t +UVM_VERBOSITY=UVM_LOW
    coverage save -onexit $ucdb_file
    run -all
    quit -sim
    lappend ucdb_list $ucdb_file
}

# 4) Merge all test UCDBs into one combined database
eval vcover merge merged_cov.ucdb $ucdb_list

# 5) Apply exclusions from cov_exclude.do and generate TXT + HTML reports
set cov_ucdb          "merged_cov.ucdb"
set cov_report_prefix "merged"
set cov_use_viewcov   1
do coverage.do
