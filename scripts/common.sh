#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
# Local operator-owned overrides; this file uses shell assignment syntax.
if [[ -f .env && ${PIES_SKIP_ENV:-0} != 1 ]]; then
    set -a
    source ./.env
    set +a
fi
export PIES_ROOT="${PIES_ROOT:-${XDG_DATA_HOME:-$HOME/.local/share}/piesfiles}"
export PIES_PORT="${PIES_PORT:-8787}" PIES_UID="$(id -u)" PIES_GID="$(id -g)"
case "$PIES_ROOT" in /*) ;; *) echo 'PIES_ROOT must be absolute' >&2; exit 1;; esac
PIES_ROOT=$(realpath -m -- "$PIES_ROOT")
case "$PIES_ROOT/" in //|"$(pwd -P)/"*) echo 'Use a dedicated directory outside the checkout' >&2; exit 1;; esac
umask 077
mkdir -p -- "$PIES_ROOT"
exec 9>"$PIES_ROOT/.operations.lock"
flock -n 9 || { echo 'Another operation is in progress' >&2; exit 1; }
