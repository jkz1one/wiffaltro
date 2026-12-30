#!/usr/bin/env python3
"""Recompile a Studio review and test it in a new isolated source assembly.

This never modifies the checkout, installed app, or Career save; never
commits or publishes. Only the pinned source review compiler's own output
may be applied, not source code or paths supplied by an imported file.
"""
import argparse
import hashlib
import json
import re
from pathlib import Path
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
from assemble_studio import ROOT, build
from build_successor_engineering_linux import EDITOR_SHA, VERSION, digest, run
from build_successor_engineering_macos import select_editor
from test_successor_schedule_wiring import environment

RATING_TARGET = "src/gameplay/season/season_player_catalog.gd"
PLAYER_TARGET = re.compile(r"src/content/players/[a-z0-9_]+\.tres")
SCHEMA = "wiffaltro-studio-source-candidate-v2"
SCHEMA_V3 = "wiffaltro-studio-source-candidate-v3"
MAX_REVIEW = 1048576


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], text=True).strip()


def clean_revision():
    if git("status", "--porcelain", "--untracked-files=all"):
        raise ValueError("Review staging requires an exact clean source checkout.")
    return git("rev-parse", "HEAD"), git("rev-parse", "HEAD^{tree}")


def read_review(path):
    if not path.is_file() or path.is_symlink() or not 0 < path.stat().st_size <= MAX_REVIEW:
        raise ValueError("Choose a regular bounded Studio review JSON.")
    raw = path.read_bytes()
    # Quick schema refusal before an expensive import. No code or paths from
    # this parse are ever used to create the modified assembly.
    value = json.loads(raw)
    if not isinstance(value, dict) or value.get("schema") not in (SCHEMA, SCHEMA_V3):
        raise ValueError("Export a self-contained v2 or v3 review from Workspace.")
    return raw


def stage(root, editor, review_bytes, revision, tree):
    project = root / "project"
    build(project)
    shutil.move(project / "ASSEMBLY.json", root / "base-assembly.json")
    original = root / "input-review.json"
    original.write_bytes(review_bytes)
    expected = root / "recompiled-review.json"
    probe = root / "verify.gd"
    shutil.copyfile(ROOT / "tools/studio/source_candidate_verify_probe.gd.txt", probe)
    apply_probe = root / "apply.gd"
    shutil.copyfile(ROOT / "tools/studio/source_candidate_apply_probe.gd.txt", apply_probe)
    empty = root / "empty"
    empty.mkdir()
    env = {key: value for key, value in environment(root / "isolated").items()
           if not key.startswith("WIFFALTRO_")}
    env["WIFFALTRO_ISOLATED_TEST"] = "1"
    engine = [str(editor), "--headless", "--audio-driver", "Dummy"]
    if subprocess.check_output([*engine, "--version"], env=env, text=True).strip() != VERSION:
        raise ValueError("Wrong Godot version.")
    cmd = [*engine, "--path", str(project)]
    run([*cmd, "--editor", "--import"], empty, env, root / "base-import.log")
    run([*cmd, "--script", str(probe), "--", str(original), str(expected)],
        empty, env, root / "recompile.log", "STUDIO_SOURCE_REVIEW_RECOMPILED_PASS")
    regenerated = expected.read_bytes()
    if regenerated != review_bytes:
        raise ValueError("Independent review regeneration did not match.")
    candidate = json.loads(regenerated)
    if candidate["schema"] not in (SCHEMA, SCHEMA_V3) or candidate["publication"] != "review_only":
        raise ValueError("Unexpected verified review authority.")
    patches = [candidate] if candidate["schema"] == SCHEMA else candidate["targets"]
    if not 1 <= len(patches) <= 49:
        raise ValueError("Unexpected number of approved source targets.")
    names = [patch["target"] for patch in patches]
    if names != sorted(set(names)) or (candidate["schema"] == SCHEMA_V3 and len(names) < 2):
        raise ValueError("Duplicate or unordered source targets.")
    old_workspace = candidate["workspace_json"].encode("utf-8")
    if sha(old_workspace) != candidate["workspace_revision"]:
        raise ValueError("Recompiled workspace hash did not match.")
    # Validate every freshly regenerated patch before any candidate source
    # write. Imported path/code text never selects an output.
    pending = []
    for patch in patches:
        target_name = patch["target"]
        if not (target_name == RATING_TARGET or PLAYER_TARGET.fullmatch(target_name)):
            raise ValueError("Unexpected verified review target.")
        target = project / target_name
        if not target.is_file() or target.is_symlink() or not target.resolve().is_relative_to(project.resolve()):
            raise ValueError("Reviewed target is not a regular source in the isolated assembly.")
        before = target.read_bytes()
        after = patch["proposed_source"].encode("utf-8")
        if sha(before) != patch["before_sha256"] or sha(after) != patch["after_sha256"] or before == after:
            raise ValueError("Recompiled content hashes did not match.")
        pending.append((target, after, patch))
    prior = root / "original-workspace.json"
    prior.write_bytes(old_workspace)
    for target, after, _ in pending:
        target.write_bytes(after)
    run([*cmd, "--editor", "--import"], empty, env, root / "candidate-import.log")
    run([*cmd, "--script", str(apply_probe), "--", str(expected), str(prior)],
        empty, env, root / "candidate-probe.log", "STUDIO_SOURCE_CANDIDATE_ASSEMBLED_PASS")
    if clean_revision() != (revision, tree) or any(digest(target) != patch["after_sha256"] for target, _, patch in pending):
        raise ValueError("Checkout or candidate changed during qualification.")
    receipt = {
        "scope": "isolated_reviewed_source_candidate_not_published",
        "source_revision": revision, "source_tree": tree,
        "review_sha256": sha(regenerated), "workspace_revision": candidate["workspace_revision"],
        "changed_fields": len(candidate["changes"]),
        "recompiled_exactly": True, "actual_detached_player_fields_verified": True,
        "old_workspace_refused": True, "career_write": False,
    }
    if candidate["schema"] == SCHEMA:
        receipt.update({field: candidate[field] for field in ("target", "before_sha256", "after_sha256")})
    else:
        receipt["targets"] = [{field: patch[field] for field in ("target", "before_sha256", "after_sha256")}
                              for patch in patches]
    (root / "qualification.json").write_text(json.dumps(receipt, sort_keys=True, indent=2) + "\n")
    print("STUDIO_SOURCE_STAGE_PASS", json.dumps(receipt, sort_keys=True), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--review", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--mac-editor-archive", type=Path)
    args = parser.parse_args()
    if sys.flags.optimize:
        parser.error("Do not disable validation.")
    revision, tree = clean_revision()
    raw = read_review(args.review.absolute())
    root = args.output.resolve()
    if root == ROOT or ROOT in root.parents:
        parser.error("Use a new output directory outside the source checkout.")
    root.mkdir(mode=0o700)
    if sys.platform == "darwin":
        if args.godot is not None or args.mac_editor_archive is None:
            parser.error("Use the pinned official Mac editor archive.")
        editor = select_editor(root, sys.platform, None, args.mac_editor_archive.resolve(), True)
    else:
        if not sys.platform.startswith("linux") or args.godot is None or args.mac_editor_archive is not None:
            parser.error("Use the pinned official Linux editor binary.")
        editor = args.godot.resolve()
        if digest(editor) != EDITOR_SHA:
            parser.error("Wrong pinned editor binary.")
    stage(root, editor, raw, revision, tree)


if __name__ == "__main__":
    main()
