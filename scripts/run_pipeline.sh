#!/usr/bin/env bash
# End-to-end pipeline:
#   1. Stage 1: run the notebook to generate traces in output/traces/
#   2. Build and unit-test the Stage 2 cache simulator
#   3. Run every trace through the simulator for each cache size
#   4. Collect all results into output/results.csv
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: scripts/run_pipeline.sh [--skip-notebook | --traces-only] [--help]

  --skip-notebook   Reuse existing traces in output/traces/ (skip step 1)
  --traces-only     Only run the notebook to regenerate traces (step 1)
  --help            Show this message

Environment:
  CACHE_SIZES  Space-separated cache sizes in bytes (default: "512 1024 2048 4096")
  SIM_ARGS     Extra simulator options, e.g. "--assoc 4 --policy fifo --flush"

The notebook always runs with .venv/bin/python (create it with 'make setup').
EOF
}

run_notebook=1
run_sim=1
for arg in "$@"; do
    case "$arg" in
        --skip-notebook) run_notebook=0 ;;
        --traces-only)   run_sim=0 ;;
        -h|--help)       usage; exit 0 ;;
        *) echo "Error: unknown option '$arg'" >&2; usage >&2; exit 2 ;;
    esac
done
if (( !run_notebook && !run_sim )); then
    echo "Error: --skip-notebook and --traces-only together leave nothing to do." >&2
    exit 2
fi

cd "$(dirname "$0")/.."

TRACE_DIR="output/traces"
RESULTS="output/results.csv"
VENV_PYTHON=".venv/bin/python"
CACHE_SIZES="${CACHE_SIZES:-512 1024 2048 4096}"
SIM_ARGS="${SIM_ARGS:-}"

if (( run_notebook )); then
    echo "==> Stage 1: generating traces (running notebook)"
    if [[ ! -x "$VENV_PYTHON" ]]; then
        echo "Error: $VENV_PYTHON not found. Run 'make setup' first (see README)." >&2
        exit 1
    fi
    # Clear old traces so stale files from a previous configuration aren't simulated.
    rm -f "$TRACE_DIR"/*.bin
    # The executed copy (with outputs) goes to output/ so the tracked notebook stays clean.
    # Only the kernel's harmless "running over TCP without encryption" warning is hidden;
    # a notebook error still fails the pipeline (pipefail keeps nbconvert's exit status).
    # Call nbconvert as a module so it can't resolve to another environment's jupyter on PATH.
    "$VENV_PYTHON" -m nbconvert --to notebook --execute \
        --output-dir output --output Systems_project_Section_1.executed.ipynb \
        Systems_project_Section_1.ipynb 2>&1 \
        | { grep -v "running over TCP without encryption" || true; }
fi

shopt -s nullglob
traces=("$TRACE_DIR"/*.bin)
if (( ${#traces[@]} == 0 )); then
    if (( run_notebook )); then
        echo "Error: the notebook ran but wrote no traces to $TRACE_DIR." >&2
    else
        echo "Error: no traces found in $TRACE_DIR. Run without --skip-notebook." >&2
    fi
    exit 1
fi
(( run_sim )) || { echo "==> Done: ${#traces[@]} traces written to $TRACE_DIR"; exit 0; }

echo "==> Stage 2: building and testing the cache simulator"
make --no-print-directory all test

echo "==> Simulating ${#traces[@]} traces x cache sizes [$CACHE_SIZES]"
# Write to a temp file and only replace results.csv if every run succeeds.
tmp="$RESULTS.tmp"
trap 'rm -f "$tmp"' EXIT
header=1
: > "$tmp"
for size in $CACHE_SIZES; do
    for trace in "${traces[@]}"; do
        flags=(--trace "$trace" --size "$size" --csv)
        (( header )) || flags+=(--no-header)
        # shellcheck disable=SC2086
        build/cache_sim "${flags[@]}" $SIM_ARGS >> "$tmp"
        header=0
    done
done

mv "$tmp" "$RESULTS"
echo "==> Done: $(( $(wc -l < "$RESULTS") - 1 )) result rows written to $RESULTS"
