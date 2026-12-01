#!/usr/bin/env bash
# Run only on an already provisioned host, at the intended Git revision.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] || { echo 'Set production PIES_ROOT and PIES_PORT in .env first' >&2; exit 1; }
exec bash scripts/start.sh
