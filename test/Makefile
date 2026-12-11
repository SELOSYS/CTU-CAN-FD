PYTHON := python3
XUNIT ?= 0
BUILD_DIR = build
TESTFW_DIR = testfw

TEST_FLAGS = -p14
TEST_OPTS_test_debug := --no-strict

clean_vunit:
	rm -rf vunit_out

clean_all:
	rm -rf vunit_out results junit_xml

# Run tests
%:
	mkdir -p results
	mkdir -p results/$@
	mkdir -p junit_xml
	rm -rf vunit_out
	VUNIT_SIMULATOR=nvc $(PYTHON) run.py $@ $(TEST_OPTS_$@) $(TEST_FLAGS) $< --xunit-xml junit_xml/$@.xml

# Convert results to HTML, pack and publish textual summary
%_logs:

# Trim long logs from generated Junit XMLs and create shorter ones
# for which HTML report can be generated and reasonably viewed
	python3 trim_junit_log.py junit_xml/$*.xml results/$*/$*.xml

# Copy plain logs and tar them
	mkdir -p results/$*/simulation_logs
	for f in vunit_out/test_output/*/output.txt; do \
  		name="$${f#vunit_out/test_output/}"; \
  		name="$${name%/output.txt}"; \
  		cp "$$f" "results/$*/simulation_logs/$${name}.log"; \
	done
	tar -czvf results/$*/simulation_logs.tar.gz results/$*/simulation_logs
	rm -rf results/$*/simulation_logs

# Generate summary only
	junit2html --summary-matrix results/$*/$*.xml > results/$*/$*_summary

# Generate HTML report
	junit2html results/$*/$*.xml results/$*/$*.html

# Sum simulation time from all tests
	cat vunit_out/test_output/*/output.txt | \
		grep "STOP called with status" | \
		grep -Eo "[0-9]+(us|ns|ps|fs)" | \
		sed 's/fs//g' | \
		sed 's/ps/000/g' | \
		sed 's/ns/000000/g' | \
		sed 's/us/000000000/g' | \
		paste -sd+ | bc > results/$*/$*.sim_time
	echo "Total simulated time is `cat results/$*/$*.sim_time` fs"

%_coverage:
	nvc --cover-merge -V --output=results/$*/$*.ncdb vunit_out/code_coverage/*.ncdb

test_report_matrix:
	junit2html --report-matrix results/test_report_matrix.html results/*/*.xml

FORCE:

PHONY: clean_vunit clean_all