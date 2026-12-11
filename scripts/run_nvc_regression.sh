#!/bin/bash
cd ..

# Build ISO compliance library
cd test/main_tb/iso-16845-compliance-tests
rm -rf build
./build.sh
cd ../..

TGTS=(
    tb_rtl_small_asic_max_feature \
    tb_rtl_medium_asic_max_feature \
    tb_rtl_big_asic_max_feature \
    tb_rtl_medium_fpga_max_feature \
    tb_rtl_medium_asic_typ_feature \
    tb_rtl_small_asic_max_compliance \
    tb_rtl_small_asic_typ_compliance \
    tb_rtl_small_asic_min_compliance \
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