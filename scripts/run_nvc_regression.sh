#!/bin/bash
cd ..

# Build ISO compliance library
cd test/main_tb/iso-16845-compliance-tests
rm -rf build
./build.sh
cd ../..

TGTS=(
    tb_rtl_test_fast_asic \
    tb_rtl_test_fast_fpga \
    tb_rtl_test_nightly \
    tb_rtl_test_compliance_full_typ \
    tb_rtl_test_compliance_full_min \
    tb_rtl_test_compliance_full_max
)

make clean_all

for tgt in "${TGTS[@]}"; do
    # Run tests
    make $tgt

    # Process logs
    make ${tgt}_logs

    # Merge coverage
    make ${tgt}_coverage
done

make test_report_matrix