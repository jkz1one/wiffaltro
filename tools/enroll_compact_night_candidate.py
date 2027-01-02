#!/usr/bin/env python3
"""Enroll only the exact opt-in compact-night isolated candidate source pins.
The old v12 renderer, default game and installed profiles are untouched.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile

import npc_current_source_profile_v13 as policy
from apply_compact_night_candidate import ROOT, OVERLAY, PATHS, require, sha

OLD_DIGEST = "75b62f6ccd0ffda4c694560d081bf41652a5d2d8631e4cb58a774e6814a8ebd1"
NEW_DIGEST = "a3aac8c57a301d05604d9a39e3b5d1d1aa5c40a432c3ce68bfddce4712dee57b"
PROFILE_SHA = "6715ea7d2cd4e9ea2cd3ae738dbe87a694d3c13e3ddd31d47828a3bb86beb8b0"
REVIEW_SHA = "cbc4eac22b5280cec480ca0a68e590e8dffb7ba00fe4dd28ecc2515bcf40db09"
PROFILE_ID = "compact-night-candidate-v1"
CHANGED = {
    "res://src/gameplay/stadium/stadium_layout_snapshot.gd",
    "res://src/presentation/stadium/stadium_light_runtime.gd",
    "res://src/presentation/stadium/stadium_property_runtime.gd",
}
NEW_COMPACT = {
    "res://src/gameplay/stadium/stadium_compact_night_snapshot.gd",
    "res://src/presentation/stadium/stadium_compact_night_visual.gd",
}
REVIEWED_UI = {
    "res://src/presentation/ui/doubleheader_pair_card.gd",
    "res://src/presentation/ui/scramble_scorecard.gd",
    "res://src/presentation/ui/season_close_card.gd",
}


def inventory(candidate, baseline):
    combined = baseline.copy()
    combined.update({p: row["current"] for p, row in candidate["replacements"].items()})
    combined.update(candidate["dependencies"])
    return combined


def map_digest(pins):
    return hashlib.sha256("".join(f"{p}:{pins[p]}\n" for p in sorted(pins)).encode()).hexdigest()


def enroll(project):
    require(project.is_absolute() and project.is_dir() and not project.is_symlink(),
            "Choose an absolute isolated candidate assembly.")
    project = project.resolve()
    require(not project.is_relative_to(ROOT.resolve()) and not ROOT.resolve().is_relative_to(project),
            "Refuse the source checkout and its ancestors.")
    require((project / "ASSEMBLY.json").is_file(), "Not a recorded source assembly.")
    # Source qualification uses the exact authored configuration, never the
    # editor's separate Studio/QA profile configuration.
    config = project / "project.godot"
    require(config.is_file() and not config.is_symlink() and
            sha(config.read_bytes()) == sha((ROOT / "project.godot").read_bytes()),
            "Exact authored configuration required in the isolated assembly.")
    manifest = json.loads((OVERLAY / "OVERLAY.json").read_bytes())
    require(manifest.get("format") == "wiffaltro-compact-night-candidate-v1", "Wrong overlay.")
    rows = manifest["files"]
    require(len(rows) == len(PATHS) and {row["path"] for row in rows} == PATHS, "Exact overlay inventory.")
    for row in rows:
        target = project / row["path"]
        require(target.is_file() and not target.is_symlink() and target.resolve().is_relative_to(project) and
                sha(target.read_bytes()) == row["after_sha256"], "Exact candidate source required: "+row["path"])
    destination = project / policy.PROFILE
    require(destination.is_file() and not destination.is_symlink() and destination.resolve().is_relative_to(project)
            and sha(destination.read_bytes()) == sha((ROOT / policy.PROFILE).read_bytes()),
            "Original trust anchor required; do not replace an unknown or already enrolled profile.")
    review_bytes = (OVERLAY / "PROFILE_REVIEW.json").read_bytes()
    require(sha(review_bytes) == REVIEW_SHA, "Exact separately reviewed decision required.")
    review = json.loads(review_bytes)

    with tempfile.TemporaryDirectory(prefix="wiffaltro-compact-pin-review-") as location:
        source = Path(location)
        # Only repository source/config. Never copy an assembled profile or save.
        shutil.copytree(ROOT / "src", source / "src")
        shutil.copyfile(ROOT / "project.godot", source / "project.godot")
        baseline = policy.baseline(source)
        before = policy.proposal(source, "compact-night-before-check", "isolated-test")
        old_pins = inventory(before, baseline)
        require(REVIEWED_UI.issubset(old_pins), "Previously reviewed UI source absent.")
        for path in REVIEWED_UI:
            old_pins.pop(path)
        require(len(old_pins) == 1246 and map_digest(old_pins) == OLD_DIGEST,
                "Previous verified literal inventory changed.")
        for resource in CHANGED | NEW_COMPACT:
            path = resource.removeprefix("res://")
            shutil.copyfile(project / path, source / path)
        candidate = policy.proposal(source, PROFILE_ID, "isolated-test")
        policy.verify(source, candidate)
        pins = inventory(candidate, baseline)
        require(set(old_pins).issubset(pins) and set(pins) - set(old_pins) == NEW_COMPACT | REVIEWED_UI
                and {p for p in old_pins if pins[p] != old_pins[p]} == CHANGED
                and len(pins) == 1251 and map_digest(pins) == NEW_DIGEST,
                "Unexpected pin addition, omission or source change.")
        # The reviewed renderer itself validates exact candidate digest,
        # revision, every rationale and dependency/fixture digest and line caps.
        output = policy.reviewed_source(candidate, review).encode("utf-8")
        require(sha(output) == PROFILE_SHA, "Rendered trust anchor bytes differ from reviewed output.")
        # Confirm EVERY actual assembled pin before installing the new anchor.
        for resource, digest in pins.items():
            path = project / resource.removeprefix("res://")
            require(path.is_file() and not path.is_symlink() and path.resolve().is_relative_to(project)
                    and sha(path.read_bytes()) == digest, "Candidate source pin mismatch: "+resource)
        destination.write_bytes(output)
        require(sha(destination.read_bytes()) == PROFILE_SHA, "Trust anchor write differs.")
    return {"count": len(pins), "digest": NEW_DIGEST, "profile_sha256": PROFILE_SHA}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    args = parser.parse_args()
    print("COMPACT_NIGHT_CANDIDATE_SOURCE_ENROLLMENT_PASS", json.dumps(enroll(args.project), sort_keys=True))
