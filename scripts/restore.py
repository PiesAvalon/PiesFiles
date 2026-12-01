"""Restore a trusted local backup into a new, empty data root (Python 3.12+)."""
from pathlib import Path, PurePosixPath
import sys
import tarfile
import tempfile

archive, root = map(Path, sys.argv[1:])
if any(p.name != ".operations.lock" for p in root.iterdir()):
    sys.exit("Restore requires an empty PIES_ROOT. Choose a fresh directory.")
with tempfile.TemporaryDirectory(dir=root) as temp:
    stage = Path(temp)
    with tarfile.open(archive, "r:gz") as tar:
        for item in tar:
            path = PurePosixPath(item.name)
            if (path.is_absolute() or not path.parts or ".." in path.parts
                    or path.parts[0] not in {"files", "state", "admin-password"}
                    or not (item.isfile() or item.isdir())):
                sys.exit("Unexpected archive entry")
            tar.extract(item, stage, filter="data")
    if not all((stage / name).is_dir() for name in ("files", "state")):
        sys.exit("Missing files or database directory")
    password = stage / "admin-password"
    if not password.is_file() or password.stat().st_size == 0:
        sys.exit("Missing administrator secret")
    password.chmod(0o600)
    for member in stage.iterdir():
        member.rename(root / member.name)
print("Restored. Run scripts/start.sh with this PIES_ROOT.")
