#!/usr/bin/env python3
"""Add the native Career lease bridge to an audited private Mac preflight copy."""
import argparse
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from build_successor_engineering_macos import (
    CAREER_BOOTSTRAP, CAREER_BUNDLE_ID, CAREER_FEATURES, CAREER_LIBRARY,
    CAREER_USER_DIR, VERSION, bundle_contents, clean_identity, digest, require, universal,
)

APP = "WiffaltroMacCareerQualification.app"
SCOPE = "offline Mac Career preflight; native bridge absent; not playable or signed"
INTERFACE_SHA = "6228db9a0be9bb154a89911a69ee7ec767f2d40004b3ed5b1d08eebf90bcd16b"
MH_DYLIB = 6


def preflight(repo, root):
    result = root / "result.json"
    require(result.is_file() and not result.is_symlink(), "missing Career preflight result")
    meta = json.loads(result.read_bytes())
    for name, value in {
        "scope": SCOPE, "app": APP, "bundle_identifier": CAREER_BUNDLE_ID,
        "main_scene": CAREER_BOOTSTRAP, "user_dir": CAREER_USER_DIR,
        "features": CAREER_FEATURES, "bridge_library": CAREER_LIBRARY, "engine": VERSION,
    }.items():
        require(meta.get(name) == value, "wrong preflight " + name)
    revision, tree, parent = clean_identity(repo)
    require((revision, tree, parent) == tuple(meta.get(k) for k in ("revision", "tree", "parent")),
            "preflight and source checkout must have the same revision, tree and parent")
    package = root / "package"
    require(package.is_dir() and not package.is_symlink() and
            {p.name for p in package.iterdir()} == {APP}, "unexpected preflight package layout")
    app = package / APP
    exe, pack = bundle_contents(app, CAREER_BUNDLE_ID)
    require(digest(exe) == meta.get("native_sha256") and digest(pack) == meta.get("pck_sha256"),
            "engine executable or mounted pack differs from the preflight")
    return app, exe, pack, meta


def library_slices(path):
    with path.open("rb") as file:
        universal(file, path.stat().st_size)
        file.seek(8)
        rows = [struct.unpack(">IIIII", file.read(20)) for _ in range(2)]
        for _, _, offset, _, _ in rows:
            file.seek(offset + 12)
            require(struct.unpack("<I", file.read(4))[0] == MH_DYLIB, "slice is not a native dylib")


def isolated(home):
    env = {k: v for k, v in os.environ.items() if not k.startswith(("WIFFALTRO_", "DYLD_"))}
    for key, leaf in (("HOME", "home"), ("XDG_DATA_HOME", "data"),
                      ("XDG_CACHE_HOME", "cache"), ("XDG_CONFIG_HOME", "config")):
        folder = home / leaf
        folder.mkdir(mode=0o700)
        env[key] = str(folder)
    return env


def build_bridge(repo, editor, work):
    env = isolated(work)
    engine = [str(editor), "--headless", "--audio-driver", "Dummy"]
    require(subprocess.check_output([*engine, "--version"], cwd=work, env=env,
                                    text=True, timeout=30).strip() == VERSION,
            "expected the pinned Godot 4.6.3 Mac editor")
    subprocess.run([*engine, "--dump-gdextension-interface"], cwd=work, env=env,
                   check=True, timeout=60)
    require(digest(work / "gdextension_interface.h") == INTERFACE_SHA, "unexpected Godot native ABI")
    source = repo / "tools" / "native" / "career"
    slices = []
    for arch in ("arm64", "x86_64"):
        dest = work / (arch + ".dylib")
        subprocess.run(["/usr/bin/xcrun", "--sdk", "macosx", "clang", "-arch", arch,
                        "-mmacosx-version-min=11.0", "-dynamiclib", "-std=c11", "-O2",
                        "-pedantic", "-Wall", "-Wextra", "-Werror",
                        "-Wl,-install_name,@rpath/" + CAREER_LIBRARY,
                        "-isystem", str(work), str(source / "record_lease.c"),
                        str(source / "godot_lease.c"), str(source / "recovery_command.c"),
                        str(source / "worker_lifetime.c"), "-o", str(dest)],
                       cwd=work, env=env, check=True, timeout=120)
        slices.append(str(dest))
    library = work / CAREER_LIBRARY
    subprocess.run(["/usr/bin/xcrun", "lipo", "-create", *slices, "-output", str(library)],
                   cwd=work, env=env, check=True, timeout=30)
    library_slices(library)
    return library


def sign_local_test_copy(app, bridge):
    # Sign nested code first. This is local ad-hoc QA only, not Developer ID,
    # notarization, Gatekeeper configuration, or permission to distribute.
    code = "/usr/bin/codesign"
    for item in (bridge, app):
        subprocess.run([code, "--force", "--sign", "-", str(item)], check=True, timeout=60)
    subprocess.run([code, "--verify", "--deep", "--strict", str(app)], check=True, timeout=60)


def stage_bridge(app, library):
    frameworks = app / "Contents" / "Frameworks"
    # Godot's native Mac export may already have an empty Frameworks
    # directory. Never follow an alias or overwrite another library.
    require(not frameworks.is_symlink(), "unexpected link in Frameworks")
    frameworks.mkdir(exist_ok=True)
    require(frameworks.is_dir() and not any(frameworks.iterdir()), "unexpected Frameworks contents")
    dest = frameworks / CAREER_LIBRARY
    with library.open("rb") as source, dest.open("xb") as output:
        shutil.copyfileobj(source, output)
    return dest


def stage(repo, source, editor, output, *, adhoc_local_qa=False):
    require(sys.platform == "darwin" and not sys.flags.optimize, "requires native macOS/Xcode")
    require(not output.exists() and not output.is_symlink(), "output must not already exist")
    output = output.resolve(strict=False)
    require(not output.is_relative_to(repo) and not output.is_relative_to(source),
            "stage outside the checkout and preflight")
    app, exe, pack, meta = preflight(repo, source)
    with tempfile.TemporaryDirectory(prefix="wiffaltro-career-native-") as temp:
        library = build_bridge(repo, editor, Path(temp))
        output.mkdir(mode=0o700)
        candidate = output / APP
        shutil.copytree(app, candidate)
        copied_exe, copied_pack = candidate / exe.relative_to(app), candidate / pack.relative_to(app)
        require(digest(copied_exe) == meta["native_sha256"] and digest(copied_pack) == meta["pck_sha256"],
                "staged game changed during copy")
        dest = stage_bridge(candidate, library)
        library_slices(dest)
        require(digest(dest) == digest(library), "staged bridge differs from native build")
        if adhoc_local_qa:
            sign_local_test_copy(candidate, dest)
            library_slices(dest)
        require(digest(copied_pack) == meta["pck_sha256"], "Career pack changed after staging")
        result = {**meta, "bridge_sha256": digest(dest),
                  "staged_executable_sha256": digest(copied_exe),
                  "signing": "adhoc-local-qa" if adhoc_local_qa else "not-signed-by-staging-tool",
                  "scope": ("private local Mac Career QA; ad-hoc, unnotarized, not run"
                            if adhoc_local_qa else
                            "private Mac Career candidate; unsigned, unnotarized, not run")}
        (output / "result.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path, help="absolute path to the native pinned editor")
    parser.add_argument("--preflight", required=True, type=Path, help="offline audited preflight directory")
    parser.add_argument("--output", required=True, type=Path, help="new output folder; preflight is not changed")
    parser.add_argument("--adhoc-local-qa", action="store_true",
                        help="locally sign the new disposable test app; not for distribution")
    args = parser.parse_args()
    if sys.platform != "darwin":
        parser.error("native macOS with Xcode command line tools is required")
    os.umask(0o077)
    stage(Path(__file__).resolve().parents[1], args.preflight.resolve(strict=True),
          args.godot.resolve(strict=True), args.output.absolute(), adhoc_local_qa=args.adhoc_local_qa)


if __name__ == "__main__":
    main()
