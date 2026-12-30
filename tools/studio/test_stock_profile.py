#!/usr/bin/env python3
"""Synthetic allow/refuse boundary tests for generated Studio profiles."""
from pathlib import Path
import tempfile
import unittest
from check_stock_profile import inspect, PIPELINE, PIPELINE_HEADER, murmur3


class StockProfileTest(unittest.TestCase):
    def test_hash_vectors(self):
        self.assertEqual(murmur3(b"", 0), 0)
        self.assertEqual(murmur3(b"foo", 0), 0xf6a5c420)
        self.assertEqual(murmur3(b"hello", 0), 0x248bfa47)

    def test_generated_cache_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            profile = Path(tmp)
            (profile / "logs").mkdir()
            (profile / "logs/godot.log").touch()
            shader = profile / "shader_cache/CanvasShaderRD" / ("a" * 64) / ("b" * 40 + ".metal.cache")
            shader.parent.mkdir(parents=True)
            shader.write_bytes(b"GDSC\x04\0\0\0")
            pipeline = profile / PIPELINE
            pipeline.parent.mkdir()
            data = b"synthetic cache bytes, not a GPU cache"
            fixture = PIPELINE_HEADER.pack(869, len(data), murmur3(data), 1, 2, 3, b"\0" * 16, 8) + data
            pipeline.write_bytes(fixture)
            self.assertEqual(inspect(profile), (1, 1, 1))
            for path, content in [
                (pipeline, fixture[:-1] + b"x"),
                (pipeline, fixture[:4] + b"\xff" * 4 + fixture[8:]),
                (pipeline, fixture[:44] + b"\x04" + fixture[45:]),
                (profile / "vulkan/pipelines.mobile.other.cache", fixture),
                (profile / "career.json", b"{}"),
                (profile / "studio_roster_drafts/deceptive.log", b"{}"),
                (shader, b"not GDSC"),
            ]:
                original = path.read_bytes() if path.exists() else None
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(content)
                with self.assertRaises(ValueError):
                    inspect(profile)
                if original is None:
                    path.unlink()
                else:
                    path.write_bytes(original)
            link = profile / "logs/godot_fake.log"
            link.symlink_to(pipeline)
            with self.assertRaises(ValueError):
                inspect(profile)


if __name__ == "__main__":
    unittest.main()
