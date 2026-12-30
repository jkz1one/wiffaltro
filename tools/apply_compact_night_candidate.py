#!/usr/bin/env python3
"""Apply the separately reviewed compact night source candidate only to a new
Forward scratch assembly. No installed game, player saves, or default build
configuration is changed. Full source-profile enrollment is a separate gate.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OVERLAY = ROOT / "drafts/successor-compact-night-v1"
PATHS = {
    "src/gameplay/stadium/stadium_compact_night_snapshot.gd",
    "src/presentation/stadium/stadium_compact_night_visual.gd",
    "src/gameplay/stadium/stadium_layout_snapshot.gd",
    "src/presentation/stadium/stadium_light_runtime.gd",
    "src/presentation/stadium/stadium_property_runtime.gd",
    "src/gameplay/season/successor_dynasty_owner_v1/workshop_apply.gd",
    "src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd",
    "src/presentation/season/successor_dynasty_owner_v1/app.gd",
}
NEW = {
    "src/gameplay/stadium/stadium_compact_night_snapshot.gd",
    "src/presentation/stadium/stadium_compact_night_visual.gd",
}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def apply(project):
    require(project.is_absolute() and project.is_dir() and not project.is_symlink(),
            "Choose a new absolute isolated assembly directory.")
    project = project.resolve()
    require(not project.is_relative_to(ROOT.resolve()) and not ROOT.resolve().is_relative_to(project),
            "Refuse the source checkout and its ancestors.")
    require((project / "ASSEMBLY.json").is_file(), "Not a recorded source assembly.")
    manifest = json.loads((OVERLAY / "OVERLAY.json").read_bytes())
    require(set(manifest) == {"format", "files"} and
            manifest["format"] == "wiffaltro-compact-night-candidate-v1", "Manifest format.")
    rows = manifest["files"]
    require(len(rows) == len(PATHS) and {r["path"] for r in rows} == PATHS, "Exact candidate inventory.")
    patches = []
    for row in rows:
        require(set(row) == {"path", "before_sha256", "after_sha256", "patch", "patch_sha256"}, "Row keys.")
        name = row["path"]
        source = project / name
        require(not source.is_symlink() and source.resolve().is_relative_to(project) and
                source.parent.is_dir() and not source.parent.is_symlink(), "Unexpected source path.")
        if name in NEW:
            require(row["before_sha256"] is None and not source.exists(), "Unexpected new source.")
        else:
            require(source.is_file() and sha(source.read_bytes()) == row["before_sha256"], "Stock source mismatch: "+name)
        require(row["patch"] == Path(name).name + ".patch", "Patch path.")
        patch = OVERLAY / row["patch"]
        require(patch.is_file() and not patch.is_symlink() and sha(patch.read_bytes()) == row["patch_sha256"], "Patch digest.")
        # Git's parsed paths must match exactly; no rename, additional file,
        # mode change or caller-directed destination is permitted.
        summary = subprocess.check_output(["git", "apply", "--numstat", str(patch)], cwd=project, text=True).splitlines()
        require(len(summary) == 1 and summary[0].split("\t")[-1] == name, "Patch target mismatch.")
        patches.append(str(patch))
    # All source and patch hashes are checked before any file is written.
    subprocess.run(["git", "apply", "--check", "--whitespace=nowarn", *patches], cwd=project, check=True)
    subprocess.run(["git", "apply", "--whitespace=nowarn", *patches], cwd=project, check=True)
    for row in rows:
        target = project / row["path"]
        require(target.is_file() and not target.is_symlink() and sha(target.read_bytes()) == row["after_sha256"],
                "Candidate bytes mismatch: " + row["path"])
    return {row["path"]: row["after_sha256"] for row in rows}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    args = parser.parse_args()
    print("COMPACT_NIGHT_CANDIDATE_OVERLAY_PASS", json.dumps(apply(args.project), sort_keys=True))
