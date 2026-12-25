# ==============================================================================
# Coverage Exclusion / Waiver File (sim/cov_exclude.do)
# ==============================================================================
# Add waived coverpoints, bins, assertions, or unreachable RTL code below.
# Always include a -comment explaining the waiver reason for review/reports.
#
# This file is automatically sourced by sim/coverage.do (used by both
# sim/run.do and sim/regression.do).
# ==============================================================================

# ------------------------------------------------------------------------------
# 1) Functional Covergroup / Coverpoint / Bin Waivers (examples)
# ------------------------------------------------------------------------------
# Exclude an entire coverpoint:
# coverage exclude -cvgpath /tb_pkg/tx_coverage_collector/cg_name/cp_name -comment "Waived: not supported in current PHY config"
#
# Exclude a specific bin:
# coverage exclude -cvgpath /tb_pkg/tx_coverage_collector/cg_name/cp_name/bin_name -comment "Waived: unreachable state combination"

# ------------------------------------------------------------------------------
# 2) Assertion / Cover Directive Waivers (examples)
# ------------------------------------------------------------------------------
# coverage exclude -scope /top/Tx_Wrapper/dut/my_tx_assertions -assert asrt_example -comment "Waived: covered in separate test"

# ------------------------------------------------------------------------------
# 3) RTL Code Coverage Waivers (statement/branch/condition/toggle examples)
# ------------------------------------------------------------------------------
# Exclude specific lines in a source file:
# coverage exclude -src ../RTL/tx_controller.sv -line 120 -code b -comment "Waived: defensive default branch"
#
# Exclude an entire testbench/helper file from code coverage:
# coverage exclude -srcfile ../clkgen.sv -comment "Waived: TB clock generator"

echo "=== Applied coverage exclusions from cov_exclude.do ==="
