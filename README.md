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

- The first cell runs `!pip install ...`. In a uv-created environment there is no `pip`, so it prints `pip: command not found`. That is harmless as long as you've installed `requirements.txt`.
- Paths are relative to the directory Jupyter starts the kernel in, which is normally the notebook's own folder.

## Outputs

Running the notebook writes two sets of traces (both git-ignored):

| Directory | Contents |
|---|---|
| `traces/` | Traces from the experiment sections (loop orders, layouts, precisions, tiling), plus small test/validation files |
| `output/traces/` | Final exported trace set for the Stage 2 simulator, named `gemm_<size>_<order>_<layout>_<precision>.bin` / `gemm_<size>_tiled_tile<T>.bin` |

Each trace record is 16 bytes, little-endian. To regenerate, just re-run the notebook.
