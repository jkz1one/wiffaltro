#!/usr/bin/env python3
"""Reject any new app data except the pinned Godot log and renderer cache."""
import argparse
from pathlib import Path
import re

# Godot 4.6.3-stable ShaderRD::_get_cache_file_relative_path and
# shader_file_header/cache_file_version define this exact format:
# https://github.com/godotengine/godot/blob/4.6.3-stable/servers/rendering/renderer_rd/shader_rd.cpp
# Its renderer_compositor_rd.cpp creates shader_cache in user:// when exported.
SHADER = re.compile(r"shader_cache/[A-Za-z0-9_]+/[a-f0-9]{64}/[a-f0-9]{40}\.(metal|vulkan)\.cache")
LOG = re.compile(r"logs/godot(?:[A-Za-z0-9_. -]*)\.log")


def inspect(profile):
    if not profile.is_dir() or profile.is_symlink():
        raise ValueError("not a regular Studio profile")
    caches = logs = 0
    for path in profile.rglob("*"):
        name = path.relative_to(profile).as_posix()
        if path.is_symlink():
            raise ValueError("profile contains a symlink")
        if path.is_dir():
            continue
        if not path.is_file():
            raise ValueError("nonregular profile entry")
        if LOG.fullmatch(name):
            logs += 1
            continue
        if SHADER.fullmatch(name):
            with path.open("rb") as handle:
                header = handle.read(8)
            if header == b"GDSC\x04\x00\x00\x00":
                caches += 1
                continue
        # Only print a path from this known disposable profile, no file
        # content, logs, saves or user metadata.
        if re.fullmatch(r"[A-Za-z0-9_./ -]{1,240}", name):
            raise ValueError("unexpected generated path: " + name)
        raise ValueError("unexpected generated entry (unrecognized filename)")
    return logs, caches


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path)
    args = parser.parse_args()
    logs, caches = inspect(args.profile)
    print(f"STUDIO_PROFILE_NO_DRAFT_OR_CAREER_WRITE logs={logs} shaders={caches}")
