#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
target=$(realpath -m "${1:?usage: backup.sh /external/path/archive.tar.gz}")
case "$target" in "$PIES_ROOT"/*) echo 'Keep backups outside PIES_ROOT' >&2; exit 1;; esac
[[ ! -e "$target" ]] || { echo 'Backup already exists' >&2; exit 1; }
tmp=$(mktemp -- "$target.XXXXXX")
running=$(docker compose ps --status running --quiet quantum)
cleanup() {
    rm -f -- "$tmp"
    if [[ -n "$running" ]]; then docker compose start quantum; fi
}
trap cleanup EXIT
if [[ -n "$running" ]]; then docker compose stop quantum; fi
if [[ -n $(find "$PIES_ROOT/files" "$PIES_ROOT/state" ! -type f ! -type d -printf x -quit) ]]; then
    echo "Backup supports regular files and directories only" >&2
    exit 1
fi
tar --hard-dereference -C "$PIES_ROOT" -czf "$tmp" files state admin-password
ln -- "$tmp" "$target"
printf 'Saved %s\n' "$target"
