#!/usr/bin/env bash
# Exercise the production host template on loopback with a temporary certificate.
set -euo pipefail
cd "$(dirname "$0")/.."
dir="$PIES_TEST_WORK/tls"
mkdir -p "$dir"
read -r http_port tls_port < <(python3 - <<'PY'
import socket
sockets = [socket.socket(), socket.socket()]
for sock in sockets:
    sock.bind(("127.0.0.1", 0))
print(*(sock.getsockname()[1] for sock in sockets))
PY
)
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=files.example.com \
    -addext subjectAltName=DNS:files.example.com -keyout "$dir/privkey.pem" \
    -out "$dir/fullchain.pem" 2>/dev/null
sed -e "s/listen 80;/listen 127.0.0.1:$http_port;/" \
    -e "s/listen 443 ssl;/listen 127.0.0.1:$tls_port ssl;/" \
    -e "s/127.0.0.1:8787/127.0.0.1:$PIES_PORT/g" nginx/files.conf.example > "$dir/default.conf"
image=$(docker inspect --format '{{.Config.Image}}' "$(docker compose ps -q gateway)")
edge="$COMPOSE_PROJECT_NAME-tls"
docker run --rm -d --name "$edge" --network host \
    -v "$dir/default.conf:/etc/nginx/conf.d/default.conf:ro" \
    -v "$dir:/etc/letsencrypt/live/files.example.com:ro" "$image" >/dev/null
trap 'docker stop "$edge" >/dev/null' EXIT
tls=(curl --noproxy '*' --silent --show-error --fail --cacert "$dir/fullchain.pem"
    --resolve "files.example.com:$tls_port:127.0.0.1")
url="https://files.example.com:$tls_port"
"${tls[@]}" --retry 6 --retry-connrefused "$url/health" >/dev/null
redirect=$(curl --noproxy '*' -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$http_port/")
[[ "$redirect" == https://files.example.com/ ]]
hash=$(cat "$PIES_TEST_WORK/share-id")
"${tls[@]}" "$url/public/api/resources/download?hash=$hash&file=%2Fpapers%2F2026%2Flarge.bin" \
    | cmp - "$PIES_ROOT/files/papers/2026/large.bin"
# Feed the header over stdin so the generated password stays out of argv.
printf 'X-Password: %s\n' "$(cat "$PIES_ROOT/admin-password")" | \
    "${tls[@]}" -X POST -H @- -o /dev/null -D - "$url/api/auth/login?username=admin" | \
    python3 -c 'import sys; assert any(h.lower().startswith("set-cookie: filebrowser_quantum_jwt=") and "; secure" in h.lower() and "; httponly" in h.lower() for h in sys.stdin)'
echo 'PASS TLS, HTTP redirect, anonymous download and Secure login cookie'
