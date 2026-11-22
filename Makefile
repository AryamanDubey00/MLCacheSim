CXX      ?= c++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra
BUILD    := build

SIM  := $(BUILD)/cache_sim
TEST := $(BUILD)/test_cache

.PHONY: all test traces pipeline clean

all: $(SIM)

$(SIM): src/cache.cpp src/cache.h | $(BUILD)
	$(CXX) $(CXXFLAGS) -o $@ src/cache.cpp

$(TEST): tests/test_cache.cpp src/cache.h | $(BUILD)
	$(CXX) $(CXXFLAGS) -o $@ tests/test_cache.cpp

$(BUILD):
	mkdir -p $@

# Run the C++ unit tests
test: $(TEST)
	./$(TEST)

# Stage 1: run the notebook to (re)generate output/traces/*.bin
traces:
	.venv/bin/python -m jupyter nbconvert --to notebook --execute --inplace Systems_project_Section_1.ipynb

# Full pipeline: traces -> simulator -> output/results.csv
pipeline:
	./scripts/run_pipeline.sh

clean:
	rm -rf $(BUILD)
