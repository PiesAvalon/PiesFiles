#!/usr/bin/env bash
# A fresh project name, data root and localhost port for every run.
set -euo pipefail
cd "$(dirname "$0")/.."
export PIES_TEST_WORK=$(mktemp -d)
export PIES_ROOT="$PIES_TEST_WORK/original"
export COMPOSE_PROJECT_NAME="pies-test-${PIES_TEST_WORK##*.}"
COMPOSE_PROJECT_NAME=${COMPOSE_PROJECT_NAME,,}
export PIES_PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
export PIES_SKIP_ENV=1
cleanup() {
    bash scripts/stop.sh >/dev/null
    rm -rf -- "$PIES_TEST_WORK"
}
trap cleanup EXIT
bash scripts/start.sh
python3 tests/acceptance.py create
bash tests/tls.sh
bash scripts/stop.sh
bash scripts/start.sh
python3 tests/acceptance.py verify
bash scripts/backup.sh "$PIES_TEST_WORK/backup.tar.gz"
bash scripts/stop.sh
export PIES_ROOT="$PIES_TEST_WORK/restored"
bash scripts/restore.sh "$PIES_TEST_WORK/backup.tar.gz"
bash scripts/start.sh
python3 tests/acceptance.py verify
python3 tests/acceptance.py delete
