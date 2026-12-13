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

MATRIX_V022_FILES = (
    "VERSION",
    "Deploy-MortonMovieMatrix.ps1", "Configure-MatrixGuest.ps1",
    "Import-MatrixOVA.ps1", "New-MatrixInstallerISO.ps1",
    "Enable-MatrixLocalAccess.ps1", "guest/compose.yaml",
    "guest/bootstrap-guest.sh", "guest/install-stack.sh",
    "guest/configure-local-access.sh",
)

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
    paths = PROJECTS[name]
    if name == "Morton-Movie-Matrix-Plex" and tuple(map(int, version.split("."))) >= (0, 2, 2):
        paths = MATRIX_V022_FILES
    for rel in paths:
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


def publish_userscript(root):
    project = root / "Doom-Watchlist"
    version_file = project / "VERSION"
    if not version_file.exists():
        return None
    version = version_file.read_text(encoding="utf-8").strip()
    source = project / "releases" / f"v{version}" / "doom-watchlist.user.js"
    data = source.read_bytes()
    header, sep, _ = data.decode("utf-8-sig").partition("// ==/UserScript==")
    if not sep or not header.startswith("// ==UserScript=="):
        raise ValueError("Doom-Watchlist: missing userscript metadata header")
    metadata = {}
    for key, value in re.findall(r"(?m)^//[ \t]*@([A-Za-z]+)[ \t]+(.+)$", header):
        metadata.setdefault(key, []).append(value.strip())
    stable_url = "https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js"
    for key, value in {
        "name": "Kyle's Doom Watchlist",
        "namespace": "kyle-doom-watchlist",
        "version": version,
        "updateURL": stable_url,
        "downloadURL": stable_url,
    }.items():
        if metadata.get(key) != [value]:
            raise ValueError(f"Doom-Watchlist: unexpected @{key}")
    subprocess.run(["node", "--check", str(source)], check=True)
    destination = project / "dist" / "doom-watchlist.user.js"
    if destination.is_symlink() or destination.parent.is_symlink():
        raise ValueError("Doom-Watchlist: unsafe publishing path")
    if destination.exists():
        previous = destination.read_bytes()
        if previous == data:
            print("Doom-Watchlist stable: unchanged")
            return None
        previous_header = previous.decode("utf-8-sig").partition("// ==/UserScript==")[0]
        match = re.search(r"(?m)^//[ \t]*@version[ \t]+(\d+\.\d+\.\d+)[ \t]*$", previous_header)
        if not match or tuple(map(int, version.split("."))) <= tuple(map(int, match[1].split("."))):
            raise ValueError("Doom-Watchlist: stable publication requires a newer version")
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(data)
    print(f"Doom-Watchlist v{version}: published to stable")
    return destination.relative_to(root).as_posix()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--stage", action="store_true", help="stage new release snapshots and the stable build")
    options = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    paths = [path for name in PROJECTS if (path := snapshot(root, name))]
    if (published := publish_userscript(root)):
        paths.append(published)
    if options.stage and paths:
        subprocess.run(["git", "add", "--", *paths], cwd=root, check=True)

if __name__ == "__main__":
    main()
