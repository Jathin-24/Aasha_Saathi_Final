#!/usr/bin/env sh
# Unit and API tests. Run scripts/setup.sh first. Needs Node 20+.
set -e
cd "$(dirname "$0")/.."
node --test tests/*.test.mjs
.venv/bin/python -m pytest -q backend/tests
echo "For the browser test, start the app, then: python tests/e2e.py http://localhost:3000"
