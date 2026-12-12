#!/usr/bin/env python3
"""Create immutable, allowlisted snapshots for the portfolio media projects."""
import argparse
import hashlib
import re
import subprocess
from pathlib import Path

PROJECTS = {
    "Morton-Movie-Matrix-Plex": (
        "VERSION", "Deploy-PlexVM.ps1", "guest/compose.yaml", "guest/bootstrap-guest.sh"
    ),
    "Doom-Watchlist": ("VERSION", "doom-watchlist.user.js"),
}

def snapshot(root, name):
    project = root / name
    version_file = project / "VERSION"
    if not version_file.exists():
        print(f"skip {name}: no VERSION yet")
        return None
    version = version_file.read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)", version, re.ASCII):
        raise ValueError(f"{name}: VERSION must be MAJOR.MINOR.PATCH")
    contents = {}
    for rel in PROJECTS[name]:
        source = project / rel
        if source.is_symlink() or not source.is_file():
            raise ValueError(f"{name}: missing or unsafe source: {rel}")
        data = source.read_bytes()
        if len(data) > 512 * 1024:
            raise ValueError(f"{name}: unexpected file size: {rel}")
        contents[rel] = data
    if name == "Doom-Watchlist" and not re.search(
        rf"(?m)^//\s*@version\s+{re.escape(version)}\s*$",
        contents["doom-watchlist.user.js"].decode("utf-8-sig"),
    ):
        raise ValueError("Doom-Watchlist: VERSION and userscript metadata differ")
    contents["SHA256SUMS"] = "".join(
        f"{hashlib.sha256(data).hexdigest()}  {path}\n" for path, data in sorted(contents.items())
    ).encode()
    dest = project / "releases" / f"v{version}"
    for parent in (project, project / "releases", dest):
        if parent.is_symlink():
            raise ValueError(f"Refusing symlink: {parent}")
    if dest.exists():
        existing = {p.relative_to(dest).as_posix(): p for p in dest.rglob("*") if p.is_file() or p.is_symlink()}
        if set(existing) != set(contents) or any(
            p.is_symlink() or p.read_bytes() != contents[rel] for rel,p in existing.items()
        ):
            raise ValueError(f"{name} v{version} is already archived. Bump VERSION; don't overwrite it.")
        print(f"{name} v{version}: unchanged")
        return None
    for rel, data in contents.items():
        path = dest / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as stream:
            stream.write(data)
    print(f"{name} v{version}: archived")
    return dest.relative_to(root).as_posix()

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--stage", action="store_true", help="git add only newly generated snapshots")
    options = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    paths = [path for name in PROJECTS if (path := snapshot(root, name))]
    if options.stage and paths:
        subprocess.run(["git", "add", "--", *paths], cwd=root, check=True)

if __name__ == "__main__":
    main()
