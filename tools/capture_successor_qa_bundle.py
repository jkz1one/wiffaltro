#!/usr/bin/env python3
"""Capture pinned generated QA slots and pages; never inspect a player profile."""
import argparse
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import tempfile
import zipfile

from verify_successor_qa_bundle import (
    FORWARD_PROFILE, LIMIT, PAGES, SLOT, TOTAL_LIMIT, check_bundle, parse_digest,
)

UNSAFE = re.compile(
    rb"-----BEGIN [^-]+PRIVATE KEY-----|github_pat_|gh[pousr]_[A-Za-z0-9_]{24,}|"
    rb"AKIA[A-Z0-9]{16}|sk-[A-Za-z0-9_-]{24,}|/workspace/|/home/agent/|/Users/|"
    rb"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}",
    re.IGNORECASE,
)
DIR_FLAGS = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
FILE_FLAGS = os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW


def private_dir(fd):
    info = os.fstat(fd)
    if not stat.S_ISDIR(info.st_mode) or info.st_uid != os.getuid() or info.st_mode & 0o077:
        raise ValueError("expected an owner-private QA directory")


def read_pinned(directory_fd, name, expected):
    with os.fdopen(os.open(name, FILE_FLAGS, dir_fd=directory_fd), "rb") as stream:
        info = os.fstat(stream.fileno())
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & 0o077 or not 0 < info.st_size <= LIMIT):
            raise ValueError("expected a bounded private generated member")
        os.set_blocking(stream.fileno(), True)
        contents = stream.read(LIMIT + 1)
    if len(contents) != info.st_size or hashlib.sha256(contents).hexdigest() != expected:
        raise ValueError("generated member differs from its independently recorded pin")
    if UNSAFE.search(contents):
        raise ValueError("privacy scan refused a generated member")
    return contents


def check_installed_wire(data, pins, primary_slot):
    parts = data.split(b"\n", 2)
    if (len(parts) != 3 or parts[0] != b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1"
            or hashlib.sha256(parts[2]).hexdigest().encode("ascii") != parts[1]):
        raise ValueError("expected the exact installed forward Career wrapper")
    body = json.loads(parts[2])
    head = body.get("head") if isinstance(body, dict) else None
    required = head.get("pages") if isinstance(head, dict) else None
    if not isinstance(required, list) or required != list(pins[:len(required)]) \
            or (primary_slot and len(required) != len(pins)):
        raise ValueError("the installed wrapper disagrees with the ordered custody pages")


def capture(root, output, commit, primary, backup, pages):
    if (root.parent != Path("/tmp") or not root.name.startswith("wiffaltro-qa-data-")
            or output.parent != root or output.suffix != ".zip"):
        raise ValueError("use a dedicated /tmp/wiffaltro-qa-data-* root and a new ZIP inside it")
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError("an exact verified source commit is required")
    for pin in (primary, backup, *pages):
        parse_digest(pin)
    if len(pages) > 128 or len(set(pages)) != len(pages):
        raise ValueError("duplicate required page or too many required pages")
    if output.exists() or output.is_symlink():
        raise FileExistsError("an existing backup is never replaced")
    with ExitStack() as scope:
        root_fd = os.open(root, DIR_FLAGS)
        scope.callback(os.close, root_fd)
        private_dir(root_fd)
        profile_fd = os.open(FORWARD_PROFILE, DIR_FLAGS, dir_fd=root_fd)
        scope.callback(os.close, profile_fd)
        private_dir(profile_fd)
        inputs = [(profile_fd, SLOT, SLOT, primary), (profile_fd, SLOT+".bak", SLOT+".bak", backup)]
        if pages:
            pages_fd = os.open(PAGES, DIR_FLAGS, dir_fd=profile_fd)
            scope.callback(os.close, pages_fd)
            private_dir(pages_fd)
            inputs.extend((pages_fd, p+".json", f"{PAGES}/{p}.json", p) for p in pages)
        with tempfile.NamedTemporaryFile(dir=root, prefix=".qa-bundle-", suffix=".tmp") as scratch:
            with zipfile.ZipFile(scratch, "w", zipfile.ZIP_DEFLATED) as packed:
                total = 0
                for fd, name, target, expected in inputs:
                    data = read_pinned(fd, name, expected)
                    if target in (SLOT, SLOT+".bak"):
                        check_installed_wire(data, pages, target == SLOT)
                    total += len(data)
                    if total > TOTAL_LIMIT - 65536:
                        raise ValueError("combined generated members exceed the size bound")
                    packed.writestr(target, data)
                packed.writestr("receipt.json", json.dumps({
                    "scope": "generated QA custody only; not Career admission",
                    "source_commit": commit, "primary_sha256": primary,
                    "backup_sha256": backup, "pages": list(pages),
                }, indent=2)+"\n")
            scratch.flush()
            os.fsync(scratch.fileno())
            scratch.seek(0)
            archive_pin = hashlib.file_digest(scratch, "sha256").hexdigest()
            report = check_bundle(scratch.name, archive_pin, primary, backup, pages)
            if report["slots"] != 2 or report["pages"] != len(pages):
                raise ValueError("independent bundle reader rejected capture")
            # Do not overwrite if another capture won the destination first.
            os.link(scratch.name, output, follow_symlinks=False)
    return {"archive": output.name, **report}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--synthetic-test-only", action="store_true", required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--head-sha256", required=True, type=parse_digest)
    parser.add_argument("--backup-sha256", required=True, type=parse_digest)
    parser.add_argument("--page", action="append", default=[], type=parse_digest)
    args = parser.parse_args()
    try:
        result = capture(args.root, args.output, args.commit, args.head_sha256,
                         args.backup_sha256, args.page)
    except (ValueError, OSError, argparse.ArgumentTypeError) as error:
        parser.exit(2, f"checkpoint capture refused: {error}\n")
    print(json.dumps(result, sort_keys=True))


if __name__ == "__main__":
    main()
