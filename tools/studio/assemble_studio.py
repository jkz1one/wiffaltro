#!/usr/bin/env python3
"""Assemble a separate Wiffaltro Studio project. Never copy profiles or saves."""
import argparse
from pathlib import Path
import shutil
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from assemble_successor import assemble
from build_successor_engineering_linux import apply_forward_catalog

# Explicit allowlist: the shipping game has no Studio scene or write path.
STUDIO_FILES = ("roster_document.gd", "roster_probe.gd", "roster_probe.tscn",
                "roster_editor.gd", "roster_editor.tscn", "editor_probe.gd", "editor_probe.tscn",
                "pitch_document.gd", "pitch_probe.gd", "pitch_probe.tscn",
                "pitch_editor.gd", "pitch_editor_probe.gd", "pitch_editor_probe.tscn",
                "economy_document.gd", "economy_probe.gd", "economy_probe.tscn",
                "economy_editor.gd", "economy_editor_probe.gd", "economy_editor_probe.tscn",
                "workspace_document.gd", "source_candidate.gd", "workspace_probe.gd", "workspace_probe.tscn",
                "workspace_editor.gd", "workspace_editor_probe.gd", "workspace_editor_probe.tscn",
                "venue_document.gd", "venue_probe.gd", "venue_probe.tscn",
                "venue_editor.gd", "venue_editor_probe.gd", "venue_editor_probe.tscn",
                "league_document.gd", "league_probe.gd", "league_probe.tscn",
                "league_editor.gd", "league_editor_probe.gd", "league_editor_probe.tscn")


def build(destination: Path) -> None:
    destination = destination.resolve()
    record = assemble(ROOT, destination, dynasty_owner=True)
    apply_forward_catalog(ROOT, destination, record)
    studio = destination / "studio"
    studio.mkdir()
    for name in STUDIO_FILES:
        source = ROOT / "tools" / "studio" / name
        if not source.is_file() or source.is_symlink():
            raise ValueError("Unexpected Studio source: " + name)
        shutil.copyfile(source, studio / name)
    project = destination / "project.godot"
    config = project.read_text()
    name = 'config/name="Wiffaltro"'
    launcher = 'run/main_scene="' + record["launcher"] + '"'
    if config.count(name) != 1 or config.count(launcher) != 1 or "config/custom_user_dir_name=" in config:
        raise ValueError("Unexpected assembled game settings")
    config = config.replace(name, 'config/name="Wiffaltro Studio"\n'
                            'config/use_custom_user_dir=true\n'
                            'config/custom_user_dir_name="WiffaltroStudio-v1"')
    config = config.replace(launcher, 'run/main_scene="res://studio/roster_editor.tscn"')
    project.write_text(config)
    print("Studio assembled separately; no career data copied. Roster editor; QA remains explicit.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    build(args.destination)
