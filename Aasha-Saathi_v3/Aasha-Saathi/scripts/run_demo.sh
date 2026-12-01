#!/usr/bin/env sh
set -e
cd "$(dirname "$0")/.."
echo "Open http://localhost:3000/?demo=1"
docker compose up --build
