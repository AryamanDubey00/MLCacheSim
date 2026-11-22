# CS532_final

Memory behavior of ML kernels: how GEMM loop order, data layout, precision and tiling affect cache behavior.

- **Stage 1** (`Systems_project_Section_1.ipynb`): Python notebook that implements GEMM variants and writes binary memory-access traces to `output/traces/`.
- **Stage 2** (`src/`): C++ cache simulator that reads a trace and reports hits, misses, a 3C miss breakdown (compulsory / conflict / capacity) and DRAM traffic.

## Prerequisites

macOS or Linux, with:

- **A C++17 compiler and `make`.** On macOS, run `xcode-select --install`. On Debian/Ubuntu, run `sudo apt install build-essential`.
- **Python 3.11 or newer**, or [uv](https://docs.astral.sh/uv/) (recommended). uv downloads Python 3.11 for you. On macOS, the built-in `python3` is usually 3.9, which is too old.

## Setup (one time)

```sh
git clone https://github.com/lmilekic/CS532_final.git
cd CS532_final
make setup
```

`make setup` creates a `.venv/` virtual environment and installs `requirements.txt`. It uses uv if installed; otherwise it looks for Python 3.11+ on your PATH. To choose an interpreter explicitly, run `PYTHON=python3.12 make setup`.

## Run the full pipeline

```sh
make pipeline
```

This takes well under a minute and:

1. Runs the notebook to generate traces in `output/traces/` (replacing any old ones).
2. Builds the simulator and runs its unit tests.
3. Simulates every trace at cache sizes of 512 B, 1 KB, 2 KB and 4 KB.
4. Writes all results to **`output/results.csv`**, one row per trace × cache size.

The notebook itself isn't modified; the executed copy, with all outputs, is saved as `output/Systems_project_Section_1.executed.ipynb`.

Options (the environment variables also work with `make pipeline`):

```sh
./scripts/run_pipeline.sh --skip-notebook                      # reuse existing traces
CACHE_SIZES="1024 4096" ./scripts/run_pipeline.sh              # cache sizes in bytes
./scripts/run_pipeline.sh --help                             # all options
SIM_ARGS="--assoc 4 --policy fifo --flush" ./scripts/run_pipeline.sh
```

Why such small caches? The notebook's default matrices are 32×32, so all three together are only 12 KB of fp32. At 8 KB and above, almost every trace shows only compulsory misses, so the default sizes stay at or below 4 KB. With the default 8-way associativity, 512 B is the smallest valid size. To model realistic cache sizes, add larger sizes to the notebook's `EXPORT_MATRIX_SIZES`. 64 or 128 is practical. 512 exceeds the notebook's 1 GB trace limit and would take hours to generate in Python.

## All commands

| Command | What it does |
|---|---|
| `make setup` | Create `.venv` and install Python dependencies (one time) |
| `make pipeline` | Full end-to-end run: traces → simulator → `output/results.csv` |
| `make traces` | Run only the notebook (Stage 1); executed copy saved to `output/` |
| `make` | Build the simulator to `build/cache_sim` |
| `make test` | Build and run the C++ unit tests |
| `make clean` | Delete `build/` |

## Working with the pieces individually

### Notebook (Stage 1)

To run it interactively, open `Systems_project_Section_1.ipynb` in VS Code or JupyterLab and select `.venv` as the kernel. Run all cells from the top, since later cells depend on earlier ones. A full run takes a few seconds. The notebook doesn't install packages itself; that's what `make setup` is for.

Before committing changes to the notebook, clear its outputs (in VS Code: "Clear All Outputs"; or `.venv/bin/python -m nbconvert --clear-output --inplace Systems_project_Section_1.ipynb`). Saved outputs include local file paths and make diffs noisy. To see a run's outputs, look at `output/Systems_project_Section_1.executed.ipynb`, which the pipeline writes.

It writes two sets of traces:

| Directory | Contents |
|---|---|
| `output/traces/` | The final exported trace set used by the pipeline, named `gemm_<size>_<order>_<layout>_<precision>.bin` and `gemm_<size>_tiled_tile<T>.bin` |
| `traces/` | Intermediate traces from the notebook's experiment sections, plus small test/validation files |

Everything in `output/`, `traces/` and `build/` is generated and git-ignored.

### Simulator (Stage 2)

The simulator reads one trace file per run, given with `--trace`; there's no fixed input directory.

```sh
build/cache_sim --trace output/traces/gemm_32_ijk_row_major_fp32.bin --size 2048
build/cache_sim --help
```

Options: `--size`, `--line`, `--assoc` (cache geometry, in bytes and ways), `--policy lru|fifo|random`, `--flush` (count dirty lines written back at the end), `--json` / `--csv` / `--no-header` (output format), and `--dump N` (print the first N decoded records, useful for checking a trace).

### Trace format

Each record is 16 bytes, little-endian, matching the C++ `TraceEntry` struct in `src/cache.h`:

| Field | Type | Meaning |
|---|---|---|
| `address` | u64 | Byte address |
| `op` | u8 | 0 = read, 1 = write |
| `core_id` | u8 | Core identifier (always 0 for now) |
| `size` | u16 | Access size in bytes |
| `tensor_tag` | u32 | 1 = A, 2 = B, 3 = C |

In Python `struct` terms this is `"<QBBHI"`. If you change it, update both the notebook (`RECORD_FORMAT`) and `TraceEntry`.
