#!/bin/bash

EF=main_tb/exclude_files/nvc_exclusions_3v_devel.txt

cd ../test

echo "Code coverage files collected from simulation:"
ls results/*/*.ncdb

echo "Merging code coverage from all runs"
nvc --cover-merge -V --output=results/merged.covdb results/*/*.ncdb

echo "Generating code coverage report..."
nvc --cover-report --output=results/code_coverage_report --exclude-file=$EF results/merged.covdb