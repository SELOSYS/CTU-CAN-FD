#!/bin/bash
cd ..

# Build ISO compliance library
cd test/main_tb/iso-16845-compliance-tests
rm -rf build
./build.sh
cd ../..

TGTS=(
    tb_rtl_medium_asic_max_feature \
    tb_rtl_medium_asic_max_compliance \
    tb_rtl_medium_asic_typ_compliance \
    tb_rtl_medium_asic_min_compliance \
    tb_rtl_medium_asic_2mbit_reference
)

make clean_all

for tgt in "${TGTS[@]}"; do
    # Run tests
    make $tgt

    # Process logs
    make ${tgt}_logs

    # Merge coverage
    make ${tgt}_coverage

    # Clean vunit compile so that logs do not overwrite
    make clean_vunit
done

make test_report_matrix