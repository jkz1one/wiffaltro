"""Unsigned compatibility comparison excludes all save data and cannot approve a pair."""
from pathlib import Path
import gzip
import hashlib
import importlib.util
import struct
import tempfile
import unittest

module_path = Path(__file__).resolve().parents[1] / "tools" / "audit_successor_upgrade_pair.py"
spec = importlib.util.spec_from_file_location("upgrade_pair", module_path)
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)

def pack(resources):
    payload = b""
    records = []
    base = 112
    for name, raw in resources:
        path = name.encode() + b"\0"
        records.append(struct.pack("<I",len(path)) + path + audit.ITEM.pack(len(payload),len(raw),hashlib.md5(raw,usedforsecurity=False).digest(),0))
        payload += raw
    header = audit.HEADER.pack(b"GDPC",3,4,6,3,2,base,base+len(payload))
    return header.ljust(base,b"\0") + payload + struct.pack("<I",len(records)) + b"".join(records)

def version(entries,pack_digest="A",engine="same",launcher="same"):
    return {"entries":entries,"raw_pack_sha256":pack_digest,"engine_sha256":engine,"launcher_sha256":launcher}

class PackAuditTests(unittest.TestCase):
    def test_exact_pack_and_lossless_compressed_copy(self):
        raw = pack([("res://src/gameplay/state.gd", b"state"), (".godot/imported/test.ctex", b"texture")])
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"game.pck"
            p.write_bytes(raw)
            q=Path(d)/"game.pck.gz"
            q.write_bytes(gzip.compress(raw))
            self.assertEqual(audit.inspect_pack(p),audit.inspect_pack(q))
            self.assertEqual(audit.inspect_pack(p)["entries"]["src/gameplay/state.gd"]["sha256"],audit.digest(b"state"))

    def test_bad_directory_names_payload_and_flags_are_refused(self):
        good=pack([("src/owner.gd", b"hello")])
        damaged=bytearray(good)
        damaged[112]^=1
        flags=bytearray(good)
        struct.pack_into("<I",flags,20,3)
        bad_offset=bytearray(good)
        struct.pack_into("<Q",bad_offset,32,9999999)
        for raw in (good[:-1],damaged,flags,bad_offset,
                    pack([("src/../secret",b"no")]),
                    pack([("src/state.gd",b"a"),("res://src/state.gd",b"b")]),
                    pack([("src/bad\0name.gd",b"c")])):
            with self.subTest(raw=raw[:8]), tempfile.TemporaryDirectory() as d:
                p=Path(d)/"corrupt.pck"; p.write_bytes(raw)
                with self.assertRaises(audit.AuditError):audit.inspect_pack(p)

    def test_no_outcome_authorizes_reuse(self):
        state={"src/save.gd":{"bytes":1,"sha256":"1"}}
        qa={"career_linux_bootstrap/qa_title.gd":{"bytes":1,"sha256":"3"}}
        asset={"ui/banner.png":{"bytes":1,"sha256":"2"}}
        old=version(state)
        cases=[
            (old,"identical_artifact"),
            (version(state,pack_digest="B"),"review_required_no_approval"),
            (version(state|asset,pack_digest="B"),"review_required_no_approval"),
            (version(state|qa,pack_digest="B"),"test_build_only"),
            (version(state|{"src/next.gd":{}},pack_digest="B"),"strict_verification_required"),
            (version({},pack_digest="B"),"strict_verification_required"),
            (version(state,engine="not the same"),"strict_verification_required"),
            (version(state,launcher="not the same"),"strict_verification_required"),
        ]
        for new,status in cases:
            with self.subTest(status=status):
                r=audit.compare(old,new)
                self.assertEqual(r["outcome"],status)
                self.assertIs(r["authorizes_snapshot_reuse"],False)

if __name__ == "__main__":
    unittest.main()
