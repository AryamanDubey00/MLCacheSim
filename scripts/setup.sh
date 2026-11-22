#!/usr/bin/env bash
# One-time setup: create .venv with Python 3.11+ and install requirements.txt.
# Uses uv if it's installed (and downloads Python 3.11 if needed); otherwise
# falls back to python3.11+ found on PATH with the standard venv module.
#
# Usage: scripts/setup.sh
#        PYTHON=/path/to/python3.12 scripts/setup.sh   # pick an interpreter explicitly
set -euo pipefail

cd "$(dirname "$0")/.."

# Don't let an already-activated venv from another project capture the install.
unset VIRTUAL_ENV

if [[ -z "${PYTHON:-}" ]] && command -v uv >/dev/null 2>&1; then
    echo "==> Using uv (Python version from .python-version)"
    uv venv --allow-existing .venv
    uv pip install --python .venv/bin/python -r requirements.txt
else
    py="${PYTHON:-}"
    if [[ -z "$py" ]]; then
        for candidate in python3.13 python3.12 python3.11 python3; do
            if command -v "$candidate" >/dev/null 2>&1 &&
               "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then
                py="$candidate"
                break
            fi
        done
    fi
    if [[ -z "$py" ]] || ! "$py" -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then
        echo "Error: Python 3.11+ not found. Install uv (https://docs.astral.sh/uv/) or Python 3.11+," >&2
        echo "       or point PYTHON at a 3.11+ interpreter." >&2
        exit 1
    fi
    echo "==> Using $py ($("$py" --version)) with venv + pip"
    "$py" -m venv .venv
    .venv/bin/python -m pip install --upgrade pip -q
    .venv/bin/python -m pip install -r requirements.txt
fi

echo "==> Setup complete: $(.venv/bin/python --version) in .venv"
