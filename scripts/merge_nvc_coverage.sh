#!/bin/bash
#
# Merge NVC code coverage databases and generate HTML report.
#
# Usage:
#   ./merge_nvc_coverage.sh [dut_config]
#
#   dut_config - small, medium or big. Merges only results of
#                "tb_rtl_<dut_config>_*" targets into:
#                   results/merged_<dut_config>.ncdb
#                   results/code_coverage_report_<dut_config>
#                Without argument, all results are merged into:
#                   results/merged.ncdb
#                   results/code_coverage_report
#
# The same exclude file is used for all DUT configurations.

set -e

EF=main_tb/exclude_files/nvc_exclusions_3v_devel.txt

cd "$(dirname "$0")/../test"

if [ -n "$1" ]; then
    SRC_GLOB="results/tb_rtl_$1_*/*.ncdb"
    MERGED=results/merged_$1.ncdb
    REPORT=results/code_coverage_report_$1
else
    SRC_GLOB="results/*/*.ncdb"
    MERGED=results/merged.ncdb
    REPORT=results/code_coverage_report
fi

echo "Code coverage files collected from simulation:"
ls $SRC_GLOB

echo "Merging code coverage into $MERGED"
nvc --cover-merge -V --output=$MERGED $SRC_GLOB

echo "Generating code coverage report into $REPORT ..."
nvc --cover-report --output=$REPORT --exclude-file=$EF $MERGED
