#!/usr/bin/env python3
"""Compare exact unsigned evidence for a Wiffaltro upgrade, never authorize one.

Inputs are two Godot 4.6.3 standalone, non-encrypted V3 PCKs or lossless
gzip copies and their exact engine and launcher files. This tool does not
read saves, execute builds, create certificates, or contain signing keys.

The PCK reader is limited to the layout used in the native qualification
builds. Format reference: https://github.com/godotengine/godot/blob/4.6.3-stable/core/io/file_access_pack.cpp
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
from pathlib import Path
import struct
import sys

MAX_PACK = 128 * 1024 * 1024
MAX_ENTRIES = 20_000
MAX_NAME = 2048
HEADER = struct.Struct("<4s5I2Q")
ITEM = struct.Struct("<QQ16sI")
TEXTURE_OR_AUDIO = (
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".ogg", ".wav", ".mp3",
    ".ctex", ".fontdata", ".ttf", ".otf",
)

class AuditError(ValueError):
    """Input is not a supported, structurally exact test artifact."""


def digest(data: bytes | memoryview) -> str:
    return hashlib.sha256(data).hexdigest()


def load_pack(path: Path) -> bytes:
    opener = gzip.open if path.suffix == ".gz" else Path.open
    with opener(path, "rb") as f:
        data = f.read(MAX_PACK + 1)
    if len(data) > MAX_PACK:
        raise AuditError("pack exceeds audited size limit")
    return data


def resource_path(raw: bytes) -> str:
    name = raw.rstrip(b"\0").decode("utf-8", "strict").removeprefix("res://")
    parts = name.split("/")
    if (not name or any(x in ("", ".", "..") for x in parts)
            or ":" in name or "\\" in name
            or any(ord(c) < 32 or ord(c) == 127 for c in name)):
        raise AuditError("non-canonical resource path")
    return name


def inspect_pack(path: Path) -> dict:
    data = load_pack(path)
    if len(data) < HEADER.size:
        raise AuditError("truncated pack header")
    magic, version, major, minor, patch, flags, base, directory = HEADER.unpack_from(data)
    if (magic, version, major, minor, patch, flags) != (b"GDPC", 3, 4, 6, 3, 2):
        raise AuditError("unsupported pack format, engine version, or flags")
    if not HEADER.size <= base <= directory <= len(data) - 4:
        raise AuditError("invalid pack offsets")
    count, = struct.unpack_from("<I", data, directory)
    if not 0 < count <= MAX_ENTRIES:
        raise AuditError("invalid pack file count")
    pos = directory + 4
    entries = {}
    ranges = []
    viewed = memoryview(data)
    for _ in range(count):
        if pos + 4 > len(data):
            raise AuditError("truncated directory")
        size, = struct.unpack_from("<I", data, pos)
        pos += 4
        if not 0 < size <= MAX_NAME or pos + size + ITEM.size > len(data):
            raise AuditError("invalid directory entry size")
        name = resource_path(data[pos:pos + size])
        pos += size
        offset, length, stored_md5, file_flags = ITEM.unpack_from(data, pos)
        pos += ITEM.size
        start = base + offset
        end = start + length
        if file_flags != 0 or name in entries or not base <= start <= end <= directory:
            raise AuditError("invalid file flags, duplicate name, or payload bounds")
        content = viewed[start:end]
        # MD5 is only the format's internal integrity check; identity uses SHA-256.
        if hashlib.md5(content, usedforsecurity=False).digest() != stored_md5:
            raise AuditError("resource bytes do not match the pack directory")
        entries[name] = {"bytes": length, "sha256": digest(content)}
        if length:
            ranges.append((start, end))
    ranges.sort()
    if any(b[0] < a[1] for a, b in zip(ranges, ranges[1:])):
        raise AuditError("overlapping resource payloads")
    return {"raw_pack_sha256": digest(viewed), "entries": entries}


def digest_file(path: Path) -> str:
    ctx = hashlib.sha256()
    size = 0
    with path.open("rb") as f:
        while block := f.read(1024 * 1024):
            ctx.update(block)
            size += len(block)
            if size > MAX_PACK:
                raise AuditError("engine or launcher exceeds audited size limit")
    if not size:
        raise AuditError("empty engine or launcher")
    return ctx.hexdigest()


def inspect_build(pack: Path, engine: Path, launcher: Path) -> dict:
    return inspect_pack(pack) | {"engine_sha256": digest_file(engine), "launcher_sha256": digest_file(launcher)}


def resource_category(name: str) -> str:
    if name == "career_linux_bootstrap/qa_title.gd":
        return "qa_bootstrap_not_for_release"
    if name.endswith(TEXTURE_OR_AUDIO):
        return "asset_requires_review"
    return "execution_or_unknown"


def compare(previous: dict, current: dict) -> dict:
    old, new = previous["entries"], current["entries"]
    changes = [
        {"path": name, "category": resource_category(name),
         "change": "added" if name not in old else "removed" if name not in new else "modified",
         "previous": old.get(name), "current": new.get(name)}
        for name in sorted(old.keys() | new.keys()) if old.get(name) != new.get(name)
    ]
    keys = ("engine_sha256", "raw_pack_sha256", "launcher_sha256")
    first = {k: previous[k] for k in keys}
    second = {k: current[k] for k in keys}
    if first["engine_sha256"] != second["engine_sha256"] or first["launcher_sha256"] != second["launcher_sha256"]:
        outcome = "strict_verification_required"
    elif any(c["category"] == "execution_or_unknown" for c in changes):
        outcome = "strict_verification_required"
    elif any(c["category"] == "qa_bootstrap_not_for_release" for c in changes):
        outcome = "test_build_only"
    elif first == second and not changes:
        outcome = "identical_artifact"
    else:
        outcome = "review_required_no_approval"
    return {
        "format": "wiffaltro-build-pair-audit-v1",
        "previous": first | {"resource_count": len(old)},
        "current": second | {"resource_count": len(new)},
        "changed_resources": changes,
        "outcome": outcome,
        "authorizes_snapshot_reuse": False,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("old-pack", "old-engine", "old-launcher", "new-pack", "new-engine", "new-launcher"):
        parser.add_argument("--" + arg, type=Path, required=True)
    args = parser.parse_args()
    try:
        old = inspect_build(args.old_pack, args.old_engine, args.old_launcher)
        new = inspect_build(args.new_pack, args.new_engine, args.new_launcher)
        print(json.dumps(compare(old, new), sort_keys=True, ensure_ascii=True, indent=2))
    except (OSError, EOFError, UnicodeError, AuditError, gzip.BadGzipFile, struct.error) as err:
        print(f"pack audit failed: {err}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
