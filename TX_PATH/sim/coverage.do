# ==============================================================================
# Shared Coverage Processing & Report Script (sim/coverage.do)
# ==============================================================================
# Called by:
#   - sim/run.do        (single test, live simulation stays open for waveforms)
#   - sim/regression.do (merged multi-test UCDB via viewcov)
#   - Standalone:       do coverage.do (defaults to merged_cov.ucdb)
#
# Optional caller variables:
#   cov_ucdb          : UCDB filename (default: merged_cov.ucdb)
#   cov_report_prefix : Prefix for TXT/HTML outputs (default: merged)
#   cov_use_viewcov   : 0 = live sim is open (run.do)
#                       1 = open UCDB offline via -viewcov (regression.do)
# ==============================================================================

if {![info exists cov_dir]} {
    set cov_dir "../covReport"
}
file mkdir $cov_dir

if {![info exists cov_ucdb]} {
    set cov_ucdb "${cov_dir}/merged_cov.ucdb"
}
if {![info exists cov_report_prefix]} {
    set cov_report_prefix "merged"
}
if {![info exists cov_use_viewcov]} {
    set cov_use_viewcov 1
}

set cov_txt_report "${cov_dir}/${cov_report_prefix}_cov_report.txt"
set cov_html_dir   "${cov_dir}/cov_html_${cov_report_prefix}"

# 1) Apply coverage exclusions (waivers) and save UCDB
if {$cov_use_viewcov} {
    if {[file exists cov_exclude.do]} {
        vsim -viewcov $cov_ucdb
        do cov_exclude.do
        coverage save $cov_ucdb
        quit -sim
    }
} else {
    if {[file exists cov_exclude.do]} {
        do cov_exclude.do
    }
    coverage save $cov_ucdb
}

# 2) Generate BOTH TXT and HTML coverage reports
vcover report -details -all -output $cov_txt_report $cov_ucdb
vcover report -html -htmldir $cov_html_dir -details -assert -cvg -code sbceft $cov_ucdb

echo "=== Coverage reports generated ==="
echo "  UCDB : $cov_ucdb"
echo "  TXT  : $cov_txt_report"
echo "  HTML : $cov_html_dir/index.html"
