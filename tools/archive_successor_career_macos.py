#!/usr/bin/env python3
"""Locally archive only the verified, staged Mac Career QA app; no upload."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import stat
import subprocess
import sys
import zipfile

sys.dont_write_bytecode = True
from stage_successor_career_macos import APP, library_slices
from build_successor_engineering_macos import (
    CAREER_BUNDLE_ID, CAREER_LIBRARY, clean_identity, digest, require, universal,
)


def inventory(app):
    require(app.is_dir() and not app.is_symlink() and app.name == APP, "wrong application")
    contents = app / "Contents"
    plist_path = contents / "Info.plist"
    require(plist_path.is_file() and not plist_path.is_symlink(), "missing plist")
    info = plistlib.loads(plist_path.read_bytes())
    exe = info.get("CFBundleExecutable")
    require(info.get("CFBundleIdentifier") == CAREER_BUNDLE_ID and
            info.get("CFBundlePackageType") == "APPL" and
            isinstance(exe, str) and exe not in ("", ".", "..") and Path(exe).name == exe,
            "wrong bundle identity")
    mandatory = {"Contents/Info.plist", f"Contents/MacOS/{exe}",
                 f"Contents/Resources/{exe}.pck", "Contents/Resources/icon.icns",
                 f"Contents/Frameworks/{CAREER_LIBRARY}", "Contents/_CodeSignature/CodeResources"}
    allowed = mandatory | {"Contents/PkgInfo", "Contents/Resources/PrivacyInfo.xcprivacy"}
    allowed_dirs = {parent.as_posix() for name in allowed for parent in Path(name).parents}
    paths = {}
    for path in app.rglob("*"):
        rel = path.relative_to(app).as_posix()
        kind = path.lstat().st_mode
        require(not stat.S_ISLNK(kind), "linked bundle entry")
        if stat.S_ISDIR(kind):
            require(rel in allowed_dirs, f"unexpected directory: {rel}")
        else:
            require(stat.S_ISREG(kind) and rel in allowed, f"unexpected file: {rel}")
            paths[rel] = path
    require(mandatory <= paths.keys(), "incomplete signed Mac bundle")
    return paths, exe


def write_archive(app, files, output):
    # Zip regular files directly, preserving their exact bytes and executable
    # mode. No profile, build logs, editor, metadata sidecars, or QA fixtures.
    with zipfile.ZipFile(output, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for rel, path in sorted(files.items()):
            z.write(path, f"{app.name}/{rel}")
    with zipfile.ZipFile(output) as z:
        expected = {f"{app.name}/{rel}": path for rel, path in files.items()}
        require(len(z.infolist()) == len(expected) and set(z.namelist()) == set(expected),
                "unexpected archive inventory")
        for row in z.infolist():
            path = expected[row.filename]
            require(row.create_system == 3 and (row.external_attr >> 16) == path.stat().st_mode,
                    "archive file permissions differ")
            with z.open(row) as handle:
                require(hashlib.file_digest(handle, "sha256").hexdigest() == digest(path),
                        "archive content differs")
        require(z.testzip() is None, "archive CRC failure")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    require(sys.platform == "darwin" and not sys.flags.optimize, "native macOS required")
    os.umask(0o077)
    repo = Path(__file__).resolve().parents[1]
    root = args.staged.absolute()
    output = args.output.absolute()
    require(root.is_dir() and not root.is_symlink() and
            {p.name for p in root.iterdir()} == {APP, "result.json"}, "unexpected staging layout")
    require(not output.exists() and not output.is_symlink() and
            not output.resolve().is_relative_to(repo) and not output.resolve().is_relative_to(root.resolve()),
            "archive must be new and outside stage and checkout")
    app = root / APP
    meta_path = root / "result.json"
    require(meta_path.is_file() and not meta_path.is_symlink(), "missing stage evidence")
    meta = json.loads(meta_path.read_bytes())
    require(clean_identity(repo) == tuple(meta[k] for k in ("revision", "tree", "parent")) and
            meta["app"] == APP and meta["signing"] == "adhoc-local-qa", "wrong stage revision or signing")
    paths, exe = inventory(app)
    native = paths[f"Contents/MacOS/{exe}"]
    pck = paths[f"Contents/Resources/{exe}.pck"]
    bridge = paths[f"Contents/Frameworks/{CAREER_LIBRARY}"]
    for path, key in ((native, "staged_executable_sha256"), (pck, "pck_sha256"), (bridge, "bridge_sha256")):
        require(digest(path) == meta[key], f"staged {key} differs")
    require(native.stat().st_mode & stat.S_IXUSR, "missing executable bit")
    with native.open("rb") as handle:
        universal(handle, native.stat().st_size)
    with pck.open("rb") as handle:
        require(handle.read(4) == b"GDPC", "missing Godot pack header")
    library_slices(bridge)
    subprocess.run(["/usr/bin/codesign", "--verify", "--deep", "--strict", str(app)],
                   check=True, timeout=60)
    write_archive(app, paths, output)
    print(json.dumps({"revision": meta["revision"], "tree": meta["tree"],
                      "pck_sha256": meta["pck_sha256"], "files": len(paths),
                      "archive_sha256": digest(output), "archive_bytes": output.stat().st_size,
                      "signing": "adhoc-local-qa", "scope": "private unnotarized QA candidate"}))


if __name__ == "__main__":
    main()
