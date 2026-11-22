#!/usr/bin/env bash
# End-to-end pipeline:
#   1. Stage 1: run the notebook to generate traces in output/traces/
#   2. Build and unit-test the Stage 2 cache simulator
#   3. Run every trace through the simulator for each cache size
#   4. Collect all results into output/results.csv
#
# Usage: scripts/run_pipeline.sh [--skip-notebook]
# Env:   CACHE_SIZES  space-separated cache sizes in bytes (default: "2048 8192 32768")
#        SIM_ARGS     extra simulator options, e.g. "--assoc 4 --policy fifo --flush"
set -euo pipefail

cd "$(dirname "$0")/.."

TRACE_DIR="output/traces"
RESULTS="output/results.csv"
PYTHON="${PYTHON:-.venv/bin/python}"
CACHE_SIZES="${CACHE_SIZES:-2048 8192 32768}"
SIM_ARGS="${SIM_ARGS:-}"

if [[ "${1:-}" != "--skip-notebook" ]]; then
    echo "==> Stage 1: generating traces (running notebook)"
    if [[ ! -x "$PYTHON" ]]; then
        echo "Error: $PYTHON not found. Set up the environment first (see README)." >&2
        exit 1
    fi
    # Clear old traces so stale files from a previous configuration aren't simulated.
    rm -f "$TRACE_DIR"/*.bin
    # Hide the kernel's harmless "running over TCP" warning; a notebook error still
    # fails the pipeline (pipefail keeps nbconvert's exit status).
    # The executed copy (with outputs) goes to output/ so the tracked notebook stays clean.
    "$PYTHON" -m jupyter nbconvert --to notebook --execute \
        --output-dir output --output Systems_project_Section_1.executed.ipynb \
        Systems_project_Section_1.ipynb 2>&1 | { grep -v "WARNING" || true; }
fi

shopt -s nullglob
traces=("$TRACE_DIR"/*.bin)
if (( ${#traces[@]} == 0 )); then
    echo "Error: no traces found in $TRACE_DIR. Run without --skip-notebook." >&2
    exit 1
fi

echo "==> Stage 2: building and testing the cache simulator"
make --no-print-directory all test

echo "==> Simulating ${#traces[@]} traces x cache sizes [$CACHE_SIZES]"
header=1
: > "$RESULTS"
for size in $CACHE_SIZES; do
    for trace in "${traces[@]}"; do
        flags=(--trace "$trace" --size "$size" --csv)
        (( header )) || flags+=(--no-header)
        # shellcheck disable=SC2086
        build/cache_sim "${flags[@]}" $SIM_ARGS >> "$RESULTS"
        header=0
    done
done

echo "==> Done: $(( $(wc -l < "$RESULTS") - 1 )) result rows written to $RESULTS"
