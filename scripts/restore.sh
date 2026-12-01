#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
python3 scripts/restore.py "${1:?usage: restore.sh /external/path/archive.tar.gz}" "$PIES_ROOT"
