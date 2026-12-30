#!/usr/bin/env python3
"""Reject any new app data except the pinned Godot log and renderer cache."""
import argparse
from pathlib import Path
import re
import struct

# Godot 4.6.3-stable ShaderRD::_get_cache_file_relative_path and
# shader_file_header/cache_file_version define this exact format:
# https://github.com/godotengine/godot/blob/4.6.3-stable/servers/rendering/renderer_rd/shader_rd.cpp
# Its renderer_compositor_rd.cpp creates shader_cache in user:// when exported.
SHADER = re.compile(r"shader_cache/[A-Za-z0-9_]+/[a-f0-9]{64}/[a-f0-9]{40}\.(metal|vulkan)\.cache")
LOG = re.compile(r"logs/godot(?:[A-Za-z0-9_. -]*)\.log")
# Exact path observed on the disposable Intel Mac runner, derived by
# RenderingDevice from the renderer method and GPU device name:
# https://github.com/godotengine/godot/blob/4.6.3-stable/servers/rendering/rendering_device.cpp
PIPELINE = "vulkan/pipelines.mobile.apple_paravirtual_device.cache"
# Pinned Vulkan driver PipelineCacheHeader, 64-bit ABI (48-byte struct).
# https://github.com/godotengine/godot/blob/4.6.3-stable/drivers/vulkan/rendering_device_driver_vulkan.h
# https://github.com/godotengine/godot/blob/4.6.3-stable/drivers/vulkan/rendering_device_driver_vulkan.cpp
PIPELINE_HEADER = struct.Struct("<IIQIII16sB3x")
MAX_PIPELINE_BYTES = 64 * 1024 * 1024


def murmur3(data, seed=0x7F07C65):
    """Public-domain MurmurHash3 x86_32, Godot's pinned default seed."""
    mask = 0xffffffff
    def mix(k):
        k = (k * 0xcc9e2d51) & mask
        k = ((k << 15) | (k >> 17)) & mask
        return (k * 0x1b873593) & mask
    h = seed
    whole = len(data) & ~3
    for (k,) in struct.iter_unpack("<I", memoryview(data)[:whole]):
        h ^= mix(k)
        h = ((h << 13) | (h >> 19)) & mask
        h = (5 * h + 0xe6546b64) & mask
    if whole < len(data):
        h ^= mix(int.from_bytes(data[whole:], "little"))
    h ^= len(data)
    h ^= h >> 16
    h = (h * 0x85ebca6b) & mask
    h ^= h >> 13
    h = (h * 0xc2b2ae35) & mask
    return h ^ (h >> 16)


def valid_pipeline_cache(path):
    length = path.stat().st_size
    if not PIPELINE_HEADER.size < length <= MAX_PIPELINE_BYTES:
        return False
    with path.open("rb") as handle:
        raw = handle.read(PIPELINE_HEADER.size)
        if len(raw) != PIPELINE_HEADER.size:
            return False
        magic, size, checksum, _vendor, _device, _driver, _uuid, abi = PIPELINE_HEADER.unpack(raw)
        # Godot may retain a worst-case allocation when the driver reports
        # a smaller serialization length. Only the declared data is hashed.
        if magic != 869 or abi != 8 or not 0 < size <= length - PIPELINE_HEADER.size:
            return False
        payload = handle.read(size)
        return len(payload) == size and murmur3(payload) == checksum


def inspect(profile):
    if not profile.is_dir() or profile.is_symlink():
        raise ValueError("not a regular Studio profile")
    caches = logs = pipelines = 0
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
        if name == PIPELINE and valid_pipeline_cache(path):
            pipelines += 1
            continue
        # Only print a path from this known disposable profile, no file
        # content, logs, saves or user metadata.
        if re.fullmatch(r"[A-Za-z0-9_./ -]{1,240}", name):
            raise ValueError("unexpected generated path: " + name)
        raise ValueError("unexpected generated entry (unrecognized filename)")
    return logs, caches, pipelines


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path)
    args = parser.parse_args()
    logs, caches, pipelines = inspect(args.profile)
    print(f"STUDIO_PROFILE_NO_DRAFT_OR_CAREER_WRITE logs={logs} shaders={caches} pipelines={pipelines}")
