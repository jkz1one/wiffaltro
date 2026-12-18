#!/usr/bin/env python3
"""Check an exact synthetic installed-career bundle before an isolated replay."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile
from contextlib import nullcontext
import zipfile

SLOT = "wiffaltro-installed-career-v1.json"
PAGES = "wiffaltro-installed-dugout-d1-pages-v1"
FORWARD_PROFILE = "WiffaltroCareerForwardQualification-v1"
LIMIT = 64 * 1024 * 1024
TOTAL_LIMIT = 512 * 1024 * 1024
HASH = re.compile(r"[0-9a-f]{64}")


def parse_digest(value):
    if not HASH.fullmatch(value):
        raise argparse.ArgumentTypeError("expected a lowercase SHA-256")
    return value


def _unique_json_object(pairs):
    value = {}
    for name, element in pairs:
        if name in value:
            raise ValueError("duplicate JSON key in Dugout D1 primary")
        value[name] = element
    return value


def _check_dugout_d1_catalog(raw, expected):
    header, checksum, body = raw.split(b"\n", 2)
    if (header != b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1"
            or checksum != hashlib.sha256(body).hexdigest().encode("ascii")):
        raise ValueError("unrecognized Dugout D1 envelope")
    value = json.loads(body.decode("utf-8"), object_pairs_hook=_unique_json_object)
    if (not isinstance(value, dict) or type(value.get("version")) is not int
            or value["version"] not in (1, 2)
            or value.get("kind") != "installed-forward-dugout-d1-draft-v1"):
        raise ValueError("expected an ordinary Dugout D1 primary")
    current = value.get("current")
    ordinary = current.get("ordinary") if isinstance(current, dict) else None
    stamped = ordinary.get("game_catalog") if isinstance(ordinary, dict) else None
    if not isinstance(stamped, str) or not HASH.fullmatch(stamped):
        raise ValueError("missing or malformed Dugout D1 catalog stamp")
    if stamped != expected:
        raise ValueError("Dugout D1 primary catalog differs from the target runtime")


def _check_bundle(path, archive_sha256, primary_sha256, backup_sha256, pages, profile,
                  dugout_d1_catalog=None):
    for digest in (archive_sha256, primary_sha256, backup_sha256, *pages):
        if not HASH.fullmatch(digest):
            raise ValueError("invalid SHA-256 pin")
    if len(set(pages)) != len(pages) or len(pages) > 128:
        raise ValueError("duplicate required page or too many required pages")
    if dugout_d1_catalog is not None and not HASH.fullmatch(dugout_d1_catalog):
        raise ValueError("invalid Dugout D1 runtime catalog")
    expected = {SLOT: primary_sha256, SLOT + ".bak": backup_sha256}
    expected.update({f"{PAGES}/{digest}.json": digest for digest in pages})
    # No symlinks or special files as the bundle itself, including a file
    # replaced between inspection and open. This is an offline Linux QA tool.
    descriptor = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(descriptor, "rb") as stream:
        info = os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode) or not 0 < info.st_size <= TOTAL_LIMIT:
            raise ValueError("invalid bundle size or type")
        os.set_blocking(stream.fileno(), True)
        if hashlib.file_digest(stream, "sha256").hexdigest() != archive_sha256:
            raise ValueError("bundle SHA-256 does not match")
        stream.seek(0)
        with zipfile.ZipFile(stream) as archive:
            entries = archive.infolist()
            names = {entry.filename for entry in entries}
            if len(entries) != len(names):
                raise ValueError("duplicate ZIP member")
            if names - {*expected, "receipt.json"}:
                raise ValueError("unexpected ZIP member")
            missing = expected.keys() - names
            if missing:
                raise ValueError(f"{len(missing)} required slot or page(s) missing")
            if sum(item.file_size for item in entries) > TOTAL_LIMIT:
                raise ValueError("total member size exceeds bound")
            for item in entries:
                mode = item.external_attr >> 16
                bound = 64 * 1024 if item.filename == "receipt.json" else LIMIT
                if (stat.S_IFMT(mode) not in {0, stat.S_IFREG}
                        or not 0 < item.file_size <= bound
                        or item.orig_filename != item.filename
                        or item.flag_bits & 1
                        or item.compress_type not in {zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED}):
                    raise ValueError("unsupported ZIP member")
                output = None
                if profile is not None and item.filename in expected:
                    target = profile / item.filename
                    if target.parent != profile:
                        target.parent.mkdir(mode=0o700, exist_ok=True)
                    fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW,
                                 0o600)
                    output = os.fdopen(fd, "wb")
                primary = bytearray() if dugout_d1_catalog is not None and item.filename == SLOT else None
                with output if output is not None else nullcontext(), archive.open(item) as member:
                    sha256 = hashlib.sha256()
                    for block in iter(lambda: member.read(128 * 1024), b""):
                        sha256.update(block)
                        if primary is not None:
                            primary.extend(block)
                        if output is not None:
                            output.write(block)
                    digest = sha256.hexdigest()
                # Receipts are informational. Only separately recorded pins
                # identify committed slots and immutable archive pages.
                if item.filename in expected and digest != expected[item.filename]:
                    raise ValueError("slot or page SHA-256 does not match")
                if primary is not None:
                    _check_dugout_d1_catalog(primary, dugout_d1_catalog)
        stream.seek(0)
        if hashlib.file_digest(stream, "sha256").hexdigest() != archive_sha256:
            raise ValueError("bundle changed during check")
    result = {"slots": 2, "pages": len(pages), "archive_sha256": archive_sha256,
              "scope": "byte custody only; game verification still required"}
    if dugout_d1_catalog is not None:
        result["ordinary_dugout_d1_catalog_matches"] = True
    return result


def check_bundle(path, archive_sha256, primary_sha256, backup_sha256, pages, *,
                 dugout_d1_catalog=None):
    """Verify byte custody only. Do not create a profile or grant game admission."""
    return _check_bundle(path, archive_sha256, primary_sha256, backup_sha256, pages, None,
                         dugout_d1_catalog)


def make_isolated_profile(path, archive_sha256, primary_sha256, backup_sha256, pages, *,
                          dugout_d1_catalog=None):
    """Copy only pinned members into a new private Linux QA data root."""
    root = Path(tempfile.mkdtemp(prefix="wiffaltro-qa-data-", dir="/tmp"))
    try:
        profile = root / FORWARD_PROFILE
        profile.mkdir(mode=0o700)
        report = _check_bundle(path, archive_sha256, primary_sha256, backup_sha256, pages, profile,
                               dugout_d1_catalog)
    except BaseException:
        shutil.rmtree(root)
        raise
    return {**report, "isolated_xdg_data_home": str(root)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path)
    parser.add_argument("--synthetic-test-only", action="store_true", required=True)
    parser.add_argument("--zip-sha256", required=True, type=parse_digest)
    parser.add_argument("--head-sha256", required=True, type=parse_digest)
    parser.add_argument("--backup-sha256", required=True, type=parse_digest)
    parser.add_argument("--page", action="append", default=[], type=parse_digest,
                        help="repeat for each required archived page digest, from the independent custody record")
    parser.add_argument("--dugout-d1-runtime-catalog", type=parse_digest,
                        help="compare only an ordinary Dugout D1 primary with a fingerprint measured independently in the target build")
    parser.add_argument("--make-isolated-profile", action="store_true",
                        help="copy only verified members to a new private Linux QA data root")
    args = parser.parse_args()
    try:
        prepare = make_isolated_profile if args.make_isolated_profile else check_bundle
        result = prepare(
            args.bundle, args.zip_sha256, args.head_sha256, args.backup_sha256, args.page,
            dugout_d1_catalog=args.dugout_d1_runtime_catalog)
    except (OSError, ValueError, zipfile.BadZipFile, RuntimeError) as err:
        parser.exit(2, f"Bundle preflight failed: {err}\n")
    print(json.dumps(result, sort_keys=True))


if __name__ == "__main__":
    main()
