"""Run only through tests/run.sh, against its disposable Compose project."""
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import sys
from urllib.error import HTTPError
from urllib.parse import quote, urlencode, urlsplit
from urllib.request import Request, ProxyHandler, build_opener

client = build_opener(ProxyHandler({}))
base = "http://127.0.0.1:" + os.environ["PIES_PORT"]
root = Path(os.environ["PIES_ROOT"])
folder = "/papers/2026"
filename = folder + "/论文 01.txt"
sample = "公开文件\n".encode()
large = b"0123456789abcdef" * (2 ** 20)
keyfile = Path(os.environ["PIES_TEST_WORK"]) / "share-id"
with client.open(base + "/", timeout=20) as page:
    key = urlsplit(page.url).path.strip("/").split("/")[-1]
    assert "/public/share/" in page.url and b"<!DOCTYPE html>" in page.read()
token = None


def call(method, path, query=None, body=None, auth=False, expected=(200,), headers=None):
    opts = dict(headers or {})
    if auth:
        opts["Cookie"] = "filebrowser_quantum_jwt=" + token
    url = base + path + ("?" + urlencode(query) if query else "")
    try:
        response = client.open(Request(url, body, opts, method=method), timeout=60)
    except HTTPError as error:
        response = error
    with response:
        data = response.read()
        if response.status not in expected:
            raise RuntimeError(f"{method} {path}: {response.status}, expected {expected}: {data[:180]!r}")
        return data


def resource(method, path, **kwargs):
    return call(method, "/api/resources", {"source": "Files", "path": path, **kwargs.pop("query", {})}, **kwargs)


def download(path):
    return call("GET", "/public/api/resources/download", {"hash": key, "file": path})


mode = sys.argv[1]
password = (root / "admin-password").read_text().strip()
token = call("POST", "/api/auth/login", {"username": "admin"},
             headers={"X-Password": quote(password, safe="")}).decode()

if mode == "create":
    keyfile.write_text(key)
    call("POST", "/api/auth/login", {"username": "admin"},
         headers={"X-Password": "invalid"}, expected=(401, 403))
    for path in ("/papers", folder):
        resource("POST", path, query={"isDir": "true"}, auth=True)
    resource("POST", filename, body=sample, auth=True)
    resource("POST", folder + "/large.bin", body=large, auth=True)
    pdf = (Path(__file__).parent / "fixtures/sample.pdf").read_bytes()
    resource("POST", folder + "/sample.pdf", body=pdf, auth=True)
    assert download(folder + "/sample.pdf") == pdf
    for path, q in ((folder + "/denied", {}), (folder + "/denied-dir", {"isDir": "true"})):
        resource("POST", path, query=q, body=b"", expected=(401, 403))
    resource("DELETE", filename, expected=(401, 403))
    resource("PUT", filename, body=b"denied", expected=(401, 403))
    for method, endpoint in (("POST", "resources"), ("PUT", "resources"), ("DELETE", "resources/bulk")):
        call(method, "/public/api/" + endpoint, {"path": filename, "hash": key}, expected=(403,))
    call("POST", "/api/resources", {"source": "Files", "path": "/large"},
         headers={"X-File-Total-Size": "1000000000"}, auth=True, expected=(413,))
    assert not (root / "files/papers/2026/denied").exists()
    assert not (root / "files/papers/2026/denied-dir").exists()
elif mode not in ("verify", "delete"):
    raise ValueError(mode)

assert key == keyfile.read_text(), "Public URL changed"
assert download(filename) == sample
listing = json.loads(call("GET", "/public/api/resources", {"hash": key, "path": folder + "/"}))
assert "论文 01.txt" in json.dumps(listing, ensure_ascii=False)
if mode == "create":
    digest = hashlib.sha256(large).digest()
    def concurrent_download(_):
        assert hashlib.sha256(download(folder + "/large.bin")).digest() == digest
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(concurrent_download, range(4)))
if mode == "delete":
    resource("DELETE", filename, auth=True)
    assert not (root / "files/papers/2026/论文 01.txt").exists()
    resource("DELETE", "/papers/", auth=True)
    assert not (root / "files/papers").exists()
call("POST", "/api/auth/logout", auth=True)
print("PASS", mode)
