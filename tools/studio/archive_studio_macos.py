#!/usr/bin/env python3
"""Archive the signed stock Studio app only, with exact inventory and bytes."""
import argparse
import json
import os
from pathlib import Path
import plistlib
import stat
import subprocess
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from archive_successor_career_macos import write_archive
from build_successor_engineering_macos import digest, require, universal
from build_studio import BUNDLE


def inventory(app):
    require(app.is_dir() and not app.is_symlink() and
            app.name == "WiffaltroStudio.app", "wrong Studio application")
    plist = app / "Contents/Info.plist"
    require(plist.is_file() and not plist.is_symlink(), "missing plist")
    info = plistlib.loads(plist.read_bytes())
    exe = info.get("CFBundleExecutable")
    require(info.get("CFBundleIdentifier") == BUNDLE and
            info.get("CFBundlePackageType") == "APPL" and
            isinstance(exe, str) and exe not in ("", ".", "..") and Path(exe).name == exe,
            "invalid Studio identity")
    mandatory = {"Contents/Info.plist", f"Contents/MacOS/{exe}",
                 f"Contents/Resources/{exe}.pck", "Contents/Resources/icon.icns",
                 "Contents/_CodeSignature/CodeResources"}
    allowed = mandatory | {"Contents/PkgInfo", "Contents/Resources/PrivacyInfo.xcprivacy"}
    parents = {parent.as_posix() for name in allowed for parent in Path(name).parents}
    files = {}
    for path in app.rglob("*"):
        rel = path.relative_to(app).as_posix()
        mode = path.lstat().st_mode
        require(not stat.S_ISLNK(mode), "linked Studio bundle entry")
        if stat.S_ISDIR(mode):
            # Godot's native export creates this empty directory even when
            # the Studio has no native extensions. Never archive it or allow
            # any contents; the extracted app still has to verify and launch.
            empty_frameworks = rel == "Contents/Frameworks" and not any(path.iterdir())
            require(rel in parents or empty_frameworks, f"unexpected directory: {rel}")
        else:
            require(stat.S_ISREG(mode) and rel in allowed, f"unexpected file: {rel}")
            files[rel] = path
    require(mandatory <= files.keys(), "incomplete signed Studio")
    return files, exe


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    require(sys.platform == "darwin" and not sys.flags.optimize, "native Mac required")
    os.umask(0o077)
    app = args.app.absolute()
    output = args.output.absolute()
    require(not output.exists() and not output.is_symlink() and
            not output.resolve().is_relative_to(app.resolve()) and
            not output.resolve().is_relative_to(Path(__file__).resolve().parents[2]),
            "archive must be new, outside app and checkout")
    files, exe = inventory(app)
    native, pack = files[f"Contents/MacOS/{exe}"], files[f"Contents/Resources/{exe}.pck"]
    require(native.stat().st_mode & stat.S_IXUSR, "missing executable bit")
    with native.open("rb") as handle:
        universal(handle, native.stat().st_size)
    with pack.open("rb") as handle:
        require(handle.read(4) == b"GDPC", "missing PCK header")
    subprocess.run(["/usr/bin/codesign", "--verify", "--deep", "--strict", str(app)],
                   check=True, timeout=60)
    write_archive(app, files, output)
    print("MAC_STUDIO_SIGNED_ARCHIVE_PASS", json.dumps({
        "files": len(files), "archive_bytes": output.stat().st_size,
        "archive_sha256": digest(output), "executable_sha256": digest(native),
        "pck_sha256": digest(pack), "scope": "private unnotarized Studio"}))


if __name__ == "__main__":
    main()
