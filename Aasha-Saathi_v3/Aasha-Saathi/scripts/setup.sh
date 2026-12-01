#!/usr/bin/env sh
# Local setup without Docker (Python 3.12+).
set -e
cd "$(dirname "$0")/.."
python3 -m venv .venv
.venv/bin/pip install -r backend/requirements-dev.txt
