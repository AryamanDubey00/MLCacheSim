# CS532_final

Memory behavior of ML kernels. Stage 1 (`Systems_project_Section_1.ipynb`) implements GEMM variants in Python and generates binary memory-access traces for the Stage 2 cache simulator.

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

Each trace record is 16 bytes, little-endian, laid out to match the C++ `TraceEntry` struct: `address` (u64), `op` (u8: 0 = read, 1 = write), `core_id` (u8), `size` (u16), `tensor_tag` (u32: 1 = A, 2 = B, 3 = C). In Python `struct` terms that's `"<QBBHI"`. To regenerate, just re-run the notebook.
