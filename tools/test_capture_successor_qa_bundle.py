"""Synthetic byte-custody tests. These are not playable saves."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

from capture_successor_qa_bundle import capture
from verify_successor_qa_bundle import FORWARD_PROFILE, PAGES, SLOT, check_bundle


def sha(data):
    return hashlib.sha256(data).hexdigest()


def wire(n, pages=()):
    body = json.dumps({"qa": n,"head": {"pages": list(pages)}}).encode()
    return b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1\n"+sha(body).encode()+b"\n"+body


class Capture(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="wiffaltro-qa-data-", dir="/tmp")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.output = self.root/"checkpoint.zip"
        self.profile = self.root/FORWARD_PROFILE
        self.profile.mkdir(mode=0o700)
        (self.profile/PAGES).mkdir(mode=0o700)
        self.page = b'{"synthetic": true}'
        self.head, self.backup = wire(2, [sha(self.page)]), wire(1)
        self.page_name = sha(self.page)+".json"
        self.put(SLOT, self.head)
        self.put(SLOT+".bak", self.backup)
        self.put(f"{PAGES}/{self.page_name}", self.page)

    def put(self, key, data):
        p = self.profile/key
        p.write_bytes(data)
        p.chmod(0o600)

    def capture(self, **kwargs):
        settings = dict(root=self.root, output=self.output, commit="a"*40,
                        primary=sha(self.head), backup=sha(self.backup), pages=[sha(self.page)])
        settings.update(kwargs)
        return capture(**settings)

    def test_round_trip_and_excludes_unlisted_files(self):
        self.put("unlisted-cache", b"not part of checkpoint")
        self.put(f"{PAGES}/{'f'*64}.json", b"unreferenced page")
        result = self.capture()
        with zipfile.ZipFile(self.output) as z:
            self.assertEqual(set(z.namelist()), {SLOT, SLOT+".bak", f"{PAGES}/{self.page_name}",
                                               "receipt.json"})
        self.assertEqual(check_bundle(self.output, result["archive_sha256"],
                                      sha(self.head), sha(self.backup), [sha(self.page)])["pages"], 1)
        self.assertEqual((self.profile/SLOT).read_bytes(), self.head)
        self.assertEqual(self.output.stat().st_mode & 0o077, 0)
        with self.assertRaises(FileExistsError):
            self.capture()

    def test_wrong_pin_and_missing_page_leave_no_backup(self):
        with self.assertRaisesRegex(ValueError, "differs"):
            self.capture(primary="0"*64)
        self.assertFalse(self.output.exists())
        with self.assertRaisesRegex(ValueError, "ordered custody"):
            self.capture(pages=[])
        (self.profile/PAGES/self.page_name).unlink()
        with self.assertRaises(FileNotFoundError):
            self.capture()
        self.assertEqual(list(self.root.iterdir()), [self.profile])

    def test_private_data_and_malformed_wrapper_refused(self):
        p = b'{"qa":"sample@example.test"}'
        self.put(SLOT, p)
        with self.assertRaisesRegex(ValueError, "privacy"):
            self.capture(primary=sha(p))
        p = b"not an installed wrapper"
        self.put(SLOT, p)
        with self.assertRaisesRegex(ValueError, "wrapper"):
            self.capture(primary=sha(p))
        self.assertFalse(self.output.exists())

    def test_symlink_and_public_profile_refused(self):
        p = self.profile/SLOT
        p.unlink()
        p.symlink_to(self.profile/(SLOT+".bak"))
        with self.assertRaises(OSError):
            self.capture()
        self.profile.chmod(0o755)
        with self.assertRaisesRegex(ValueError, "private"):
            self.capture()
        self.assertFalse(self.output.exists())


if __name__ == "__main__":
    unittest.main()
