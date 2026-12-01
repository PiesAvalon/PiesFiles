"""Publish a persistent, anonymous Quantum folder share at the site root."""
import json
import re
from pathlib import Path
from urllib.parse import quote
from urllib.request import Request, build_opener

client = build_opener()
base = "http://quantum:8080"
title = "Pies File Sharing"


def request(path, *, method="GET", headers=None, payload=None):
    headers = dict(headers or {})
    body = None
    if payload is not None:
        body = json.dumps(payload).encode()
        headers["Content-Type"] = "application/json"
    with client.open(Request(base + path, body, headers, method=method), timeout=30) as response:
        return response.read()


password = Path("/run/secrets/admin_password").read_text().rstrip("\n")
token = request("/api/auth/login?username=admin", method="POST", headers={"X-Password": quote(password, safe="")})
client.addheaders = [("Cookie", "filebrowser_quantum_jwt=" + token.decode())]
shares = json.loads(request("/api/share?source=Files&path=%2F")) or []
existing = [s for s in shares if s.get("title") == title]
if existing:
    share = existing[0]
    restricted = ("hasPassword", "disableAnonymous", "disableDownload", "allowedUsernames", "expire")
    writable = ("allowCreate", "allowModify", "allowDelete", "allowReplacements")
    if share.get("shareType") != "normal" or any(share.get(k) for k in writable + restricted):
        raise SystemExit("The homepage share permissions changed. Review it in Quantum.")
else:
    share = json.loads(request("/api/share", method="POST", payload={
        "source": "Files", "path": "/", "title": title, "shareType": "normal",
        "allowCreate": False, "allowModify": False, "allowDelete": False,
        "sidebarLinks": [{"name": "Download", "category": "download", "target": "#", "icon": "download"}],
    }))
key = share["hash"]
if not re.fullmatch(r"[a-zA-Z0-9_-]+", key):
    raise SystemExit("Unexpected public share ID")
temp = Path("/entry/home.tmp")
temp.write_text(f"return 302 /public/share/{key}/;\n")
temp.replace("/entry/home.conf")

request("/api/auth/logout", method="POST")
