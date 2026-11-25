CXX      ?= c++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra
BUILD    := build

SIM  := $(BUILD)/cache_sim
TEST := $(BUILD)/test_cache

.PHONY: all setup test traces notebook pipeline clean

all: $(SIM)

$(SIM): src/cache.cpp src/cache.h | $(BUILD)
	$(CXX) $(CXXFLAGS) -o $@ src/cache.cpp

$(TEST): tests/test_cache.cpp src/cache.h | $(BUILD)
	$(CXX) $(CXXFLAGS) -o $@ tests/test_cache.cpp

$(BUILD):
	mkdir -p $@

# One-time: create .venv (Python 3.11+) and install requirements.txt
setup:
	./scripts/setup.sh

# Run the C++ unit tests
test: $(TEST)
	./$(TEST)

# Stage 1: run trace_gen.py to (re)generate output/traces/*.bin
traces:
	./scripts/run_pipeline.sh --traces-only

# Execute the exploration notebook end to end; the executed copy goes to output/
notebook:
	.venv/bin/python -m nbconvert --to notebook --execute \
		--output-dir output --output Systems_project_Section_1.executed.ipynb \
		Systems_project_Section_1.ipynb

# Full pipeline: traces -> simulator -> output/results.csv
pipeline:
	./scripts/run_pipeline.sh

clean:
	rm -rf $(BUILD)
