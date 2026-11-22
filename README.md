# CS532_final

Memory behavior of ML kernels.

- **Stage 1** (`Systems_project_Section_1.ipynb`) implements GEMM variants in Python and generates binary memory-access traces in `output/traces/`.
- **Stage 2** (`src/`) is a C++ cache simulator that reads one trace file and reports hits, misses, 3C miss breakdown and DRAM traffic.

## Quick start: full pipeline

After setting up the Python environment (below), run everything end to end:

```sh
make pipeline        # or: ./scripts/run_pipeline.sh
```

This runs the notebook to generate traces, builds the simulator and runs its unit tests, then simulates every trace at several cache sizes and writes all results to `output/results.csv`. It takes a few seconds.

Options:

```sh
./scripts/run_pipeline.sh --skip-notebook                    # reuse existing traces
CACHE_SIZES="1024 4096" ./scripts/run_pipeline.sh            # choose cache sizes (bytes)
SIM_ARGS="--assoc 4 --policy fifo --flush" ./scripts/run_pipeline.sh
```

Requires a C++17 compiler and `make` (on macOS: `xcode-select --install`).

## Running the notebook

Requires Python 3.11+.

### 1. Set up an environment

With [uv](https://docs.astral.sh/uv/):

```sh
uv venv
uv pip install -r requirements.txt
```

Or with plain `venv` + pip:

```sh
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 2. Run it

**Interactively:** open the notebook in VS Code (or JupyterLab) and select the `.venv` Python as the kernel. Run all cells from the top. Later cells depend on functions defined earlier.

**From the command line** (runs every cell and saves the outputs back into the notebook):

```sh
.venv/bin/python -m jupyter nbconvert --to notebook --execute --inplace Systems_project_Section_1.ipynb
```

A full run takes about 20 seconds.

### Notes

- The notebook does not install anything itself. Make sure `requirements.txt` is installed in the environment the kernel uses.
- Paths are relative to the directory Jupyter starts the kernel in, which is normally the notebook's own folder.

## Outputs

Running the notebook writes two sets of traces (both git-ignored):

| Directory | Contents |
|---|---|
| `traces/` | Traces from the experiment sections (loop orders, layouts, precisions, tiling), plus small test/validation files |
| `output/traces/` | Final exported trace set for the Stage 2 simulator, named `gemm_<size>_<order>_<layout>_<precision>.bin` / `gemm_<size>_tiled_tile<T>.bin` |

The pipeline also writes `output/results.csv` (one row per trace × cache size).

Each trace record is 16 bytes, little-endian, laid out to match the C++ `TraceEntry` struct: `address` (u64), `op` (u8: 0 = read, 1 = write), `core_id` (u8), `size` (u16), `tensor_tag` (u32: 1 = A, 2 = B, 3 = C). In Python `struct` terms that's `"<QBBHI"`. To regenerate, just re-run the notebook.

## Cache simulator (Stage 2)

Build and test:

```sh
make          # builds build/cache_sim
make test     # builds and runs the unit tests
```

Run on a single trace (the path is passed in; there is no fixed input directory):

```sh
build/cache_sim --trace output/traces/gemm_32_ijk_row_major_fp32.bin --size 2048
build/cache_sim --help    # all options: --line, --assoc, --policy lru|fifo|random, --flush, --json, --csv, --dump N
```

Note: with the default 32×32 matrices, all three matrices (12 KB of fp32) fit in the default 32 KB cache, so every trace shows only compulsory misses at that size. Use smaller caches (as the pipeline does) or larger matrices to see differences between loop orders, layouts and tiling.
