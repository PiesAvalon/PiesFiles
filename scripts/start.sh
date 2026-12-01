#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
mkdir -p "$PIES_ROOT"/{files,state,entry}
# Nginx master reads the entry include; application and init run as this UID.
if [[ ! -e "$PIES_ROOT/admin-password" ]]; then
    python3 -c 'import secrets; print(secrets.token_urlsafe(32))' > "$PIES_ROOT/admin-password.tmp"
    mv "$PIES_ROOT/admin-password.tmp" "$PIES_ROOT/admin-password"
fi
[[ -s "$PIES_ROOT/admin-password" ]] || { echo 'Empty admin-password' >&2; exit 1; }
docker compose up -d --wait --wait-timeout 150
# Re-read the redirect if the administrator replaced the share between starts.
docker compose exec -T gateway nginx -s reload </dev/null
printf 'Browse http://127.0.0.1:%s/   Manage /admin (admin)\nPassword file: %s/admin-password\n' "$PIES_PORT" "$PIES_ROOT"
