"""Native read-only handoff tests using isolated fake installation and save."""
import hashlib
import base64
import json
import fcntl
import os
from pathlib import Path
import subprocess
import tempfile
import time

TOOLS = Path(__file__).resolve().parents[2]
FEATURE = "-DWIFFALTRO_FORWARD_CATALOG"
COMPAT = "-DWIFFALTRO_COMPAT_READER"
FLAGS = ["cc", "-std=c11", "-Wall", "-Wextra", "-Werror", "-O2"]
TRACK = "save-compat/doubleheader-d1-v1"
PROFILE = "WiffaltroCareerForwardQualification-v1"
NAME = "wiffaltro-installed-career-v1.json"
ARG = "--doubleheader-d1-compat-read-v1="

WORKER = r'''
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
int main(int argc, char **argv) {
    if (argc != 6 || strcmp(argv[1], "--headless") || strcmp(argv[2], "--fixed-fps")
            || strcmp(argv[3], "60") || strcmp(argv[4], "--")
            || strncmp(argv[5], "--dugout-d1-read-v1=", sizeof "--dugout-d1-read-v1=" - 1)
            || !getenv("COMPAT_TEST_TICKET")
            || strcmp(argv[5]+sizeof "--dugout-d1-read-v1=" - 1, getenv("COMPAT_TEST_TICKET"))) return 11;
    if (fcntl(198, F_GETFD) >= 0 || errno != EBADF) return 12;
    const char *root = getenv("XDG_DATA_HOME");
    if (!root || !strstr(root, "/save-compat/doubleheader-d1-v1")) return 13;
    char stub[5] = {0};
    char path[4096];
    const ssize_t length = readlink("/proc/self/exe", path, sizeof(path)-1);
    if (length < 10 || (size_t)length+1 >= sizeof(path)) return 14;
    path[length] = '\0';
    char *ext = strrchr(path, '.');
    if (!ext) return 14;
    strcpy(ext, ".pck");
    int fd = open(path, O_RDONLY);
    if (fd < 0 || read(fd, stub, 4) != 4 || strcmp(stub, "PACK")) return 14;
    close(fd);
    const char *barrier = getenv("COMPAT_TEST_BARRIER");
    if (barrier) {
        int mark = open(barrier, O_CREAT|O_EXCL|O_WRONLY, 0600);
        char ready[4096];
        if (mark < 0 || snprintf(ready, sizeof ready, "%s-run", barrier) >= (int)sizeof ready) return 15;
        close(mark);
        for (unsigned int i=0; i<600 && access(ready, F_OK) != 0; ++i) usleep(5000);
        if (access(ready, F_OK) != 0) return 15;
    }
    puts("archive read dispatched");
    return 0;
}
'''


def test(root):
    install = root / "install"
    old = install / TRACK
    old.mkdir(parents=True)
    data = root / "data"
    profile = data / PROFILE
    snapshot = profile / TRACK / PROFILE
    snapshot.mkdir(parents=True)
    for d in [profile, snapshot, snapshot.parent]:
        d.chmod(0o700)
    primary = snapshot / NAME
    backup = snapshot / (NAME + ".bak")
    files = {primary: b"unpaid", backup: b"draft", profile / NAME: b"live"}
    for p, b in files.items():
        p.write_bytes(b)
        p.chmod(0o600)
    launcher = install / "Wiffaltro"
    owner = install / "Wiffaltro.x86_64"
    fake = root / "stub.c"
    fake.write_text(WORKER)
    exe = old / "Wiffaltro.x86_64"
    pack = old / "Wiffaltro.pck"
    old_launcher = old / "Wiffaltro"
    pack.write_bytes(b"PACK")
    old_launcher.write_bytes(b"legacy launcher")
    cur = TOOLS / "successor_career_linux_launcher.c"
    subprocess.run([*FLAGS, FEATURE, COMPAT, cur, "-o", launcher, "-lcrypto"], check=True)
    subprocess.run([*FLAGS, Path(__file__).with_name("test_owner.c"), "-o", owner], check=True)
    subprocess.run([*FLAGS, fake, "-o", exe], check=True)
    digests = [hashlib.sha256(p.read_bytes()).hexdigest() for p in (exe, pack, old_launcher)]
    job = {"revision": "a"*64, "page": "b"*64, "nonce": "c"*64}

    def encode(value):
        return base64.b64encode(json.dumps(value, separators=(",", ":"), sort_keys=True).encode()).decode()

    ticket = encode(job)
    good = ARG + ":".join(digests + [ticket])
    env = {**os.environ, "XDG_DATA_HOME": str(data), "COMPAT_TEST_TICKET": ticket}

    def run(arg, held=True, success=False):
        cmd = [owner, launcher, arg] if held else [launcher, arg]
        r = subprocess.run(cmd, env=env, capture_output=True, check=False, timeout=5)
        assert (r.returncode == 0) == success, (r.returncode, r.stderr)
        assert (r.stdout == b"archive read dispatched\n") == success
        assert all(p.read_bytes() == b for p, b in files.items())

    run(good, success=True)
    run(good, held=False)
    for i in range(3):
        tampered = digests[:]
        tampered[i] = "0" * 64
        run(ARG + ":".join(tampered + [ticket]))
    run(good[:-1] + "/.")
    run(ARG + ":".join(digests + ["A" * 444]))
    run(ARG + ":".join(digests + [encode({**job, "part": "standard_d1"})]))
    run(ARG + ":".join(digests + [encode({**job, "revision": "!" * 64})]))
    for p in (pack, primary, backup):
        retained = p.with_name(p.name + "-retained")
        p.rename(retained)
        p.symlink_to(retained)
        # Temporarily remove alias paths from the byte check if needed; they
        # still resolve to the exact bytes but must be refused by the launcher.
        run(good)
        p.unlink()
        retained.rename(p)
    snapshot_fd = os.open(snapshot, os.O_RDONLY | os.O_DIRECTORY)
    try:
        fcntl.flock(snapshot_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        run(good)
    finally:
        os.close(snapshot_fd)
    started = root / "worker-entered"
    ready = started.with_name(started.name + "-run")
    child = subprocess.Popen([owner, launcher, good], env={**env, "COMPAT_TEST_BARRIER": str(started)},
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        deadline = time.monotonic() + 3
        while not started.exists() and time.monotonic() < deadline and child.poll() is None:
            time.sleep(0.01)
        assert started.exists()
        # The replacement has the same bytes. The exact named artifact pin
        # must nevertheless reject its different inode after the worker.
        pack.rename(pack.with_suffix(".pck-previous"))
        pack.write_bytes(b"PACK")
        ready.touch()
        child.communicate(timeout=5)
        assert child.returncode == 3
        pack.unlink()
        pack.with_suffix(".pck-previous").rename(pack)
    finally:
        if child.poll() is None:
            child.kill()
            child.communicate()
    assert all(p.read_bytes() == b for p, b in files.items())
    stage = snapshot / (NAME + ".tmp")
    stage.write_bytes(b"staged")
    stage.chmod(0o600)
    run(good)
    stage.unlink()
    ordinary = root / "ordinary"
    subprocess.run([*FLAGS, FEATURE, cur, "-o", ordinary], check=True)
    denied = subprocess.run([ordinary, good], env=env, capture_output=True, check=False, timeout=5)
    assert denied.returncode == 3 and b"does not accept launch arguments" in denied.stderr
    run(good, success=True)


def test_stage(root):
    profile = root / "data" / PROFILE
    pages = profile / "wiffaltro-installed-dugout-d1-pages-v1"
    pages.mkdir(parents=True)
    profile.chmod(0o700)
    pages.chmod(0o700)
    install = root / "install"
    install.mkdir()
    launcher = install / "Wiffaltro"
    owner = install / "Wiffaltro.x86_64"
    cur = TOOLS / "successor_career_linux_launcher.c"
    subprocess.run([*FLAGS, FEATURE, COMPAT, cur, "-o", launcher, "-lcrypto"], check=True)
    subprocess.run([*FLAGS, Path(__file__).with_name("test_owner.c"), "-o", owner], check=True)
    contents = [b"current held", b"previous draft", b"page 1", b"page 2", b"page 3"]
    hashes = [hashlib.sha256(b).hexdigest() for b in contents]
    paths = [profile / NAME, profile / (NAME + ".bak"), *[pages / (h + ".json") for h in hashes[2:]]]
    for f, body in zip(paths, contents):
        f.write_bytes(body)
        f.chmod(0o600)
    final = profile / TRACK / PROFILE
    exact = "--doubleheader-d1-compat-stage-v1=" + ":".join(hashes)
    env = {**os.environ, "XDG_DATA_HOME": str(profile.parent)}

    def run(arg, success=False, held=True):
        cmd = [owner, launcher, arg] if held else [launcher, arg]
        proc = subprocess.run(cmd, env=env, capture_output=True, check=False, timeout=5)
        assert (proc.returncode == 0) == success, proc.returncode
        assert proc.stdout == (b"compat archive staged\n" if success else b"")
        assert all(f.read_bytes() == b for f, b in zip(paths, contents))

    run(exact, held=False)
    for n in range(5):
        wrong = hashes[:]
        wrong[n] = "0" * 64
        run("--doubleheader-d1-compat-stage-v1=" + ":".join(wrong))
        assert not final.exists()
    for path in [paths[0], paths[-1]]:
        moved = path.with_name(path.name + ".old")
        path.rename(moved)
        path.symlink_to(moved)
        run(exact)
        path.unlink()
        moved.rename(path)
        assert not final.exists()
    stage = profile / (NAME + ".bak.tmp")
    stage.write_bytes(b"unfinished transaction")
    stage.chmod(0o600)
    run(exact)
    assert not final.exists() and stage.read_bytes() == b"unfinished transaction"
    stage.unlink()
    run(exact, success=True)
    staged = [final / f.relative_to(profile) for f in paths]
    assert all(f.read_bytes() == b for f, b in zip(staged, contents))
    assert all(f.stat().st_mode & 0o777 == 0o600 for f in staged)
    assert all(src.stat().st_ino != dst.stat().st_ino for src, dst in zip(paths, staged))
    fingerprints = [(f.stat().st_ino, f.stat().st_mtime_ns) for f in staged]
    run(exact)
    assert fingerprints == [(f.stat().st_ino, f.stat().st_mtime_ns) for f in staged]
    assert all(f.read_bytes() == b for f, b in zip(staged, contents))
    assert not list((profile / "save-compat").glob(".pending-*"))



def test_standard_stage(root):
    profile = root / "data" / PROFILE
    profile.mkdir(parents=True, mode=0o700)
    install = root / "install"
    install.mkdir()
    launcher = install / "Wiffaltro"
    owner = install / "Wiffaltro.x86_64"
    cur = TOOLS / "successor_career_linux_launcher.c"
    subprocess.run([*FLAGS, FEATURE, COMPAT, "-DWIFFALTRO_STANDARD_COMPAT_STAGE",
                    cur, "-o", launcher, "-lcrypto"], check=True)
    subprocess.run([*FLAGS, Path(__file__).with_name("test_owner.c"), "-o", owner], check=True)
    stock = install / "stock"
    subprocess.run([*FLAGS, FEATURE, cur, "-o", stock], check=True)
    paired_only = install / "paired-only"
    subprocess.run([*FLAGS, FEATURE, COMPAT, cur, "-o", paired_only, "-lcrypto"], check=True)
    originals = {profile / NAME: b"standard committed primary",
                 profile / (NAME + ".bak"): b"standard committed backup"}
    for path, data in originals.items():
        path.write_bytes(data)
        path.chmod(0o600)
    pins = [hashlib.sha256(data).hexdigest() for data in originals.values()]
    guard = "--standard-base-compat-stage-v1="
    exact = guard + ":".join(pins)
    env = {**os.environ, "XDG_DATA_HOME": str(profile.parent)}
    archive = profile / "save-compat" / "standard-base-v1" / PROFILE

    def run(arg, success=False, held=True):
        command = [owner, launcher, arg] if held else [launcher, arg]
        result = subprocess.run(command, env=env, capture_output=True, check=False, timeout=5)
        assert result.returncode == (0 if success else 3), result
        assert result.stdout == (b"compat archive staged\n" if success else b"")
        assert all(path.read_bytes() == data for path, data in originals.items())

    for default_launcher in (stock, paired_only):
        disabled = subprocess.run([default_launcher, exact], env=env, capture_output=True, check=False, timeout=5)
        assert disabled.returncode == 3 and b"does not accept launch arguments" in disabled.stderr
    run(exact, held=False)
    run(guard + ":".join(reversed(pins)))
    run(guard + pins[0])
    run(guard + ":".join([*pins, pins[0]]))
    assert not (profile / "save-compat").exists()
    stage = profile / (NAME + ".bak.tmp")
    stage.write_bytes(b"unfinished transaction")
    stage.chmod(0o600)
    run(exact)
    assert not archive.exists() and stage.read_bytes() == b"unfinished transaction"
    stage.unlink()
    run(exact, success=True)
    assert {f.name for f in archive.iterdir()} == {f.name for f in originals}
    for path, data in originals.items():
        staged = archive / path.name
        assert staged.read_bytes() == data and staged.stat().st_mode & 0o777 == 0o600
        assert staged.stat().st_ino != path.stat().st_ino
    fingerprints = {f.name: (f.stat().st_ino, f.stat().st_mtime_ns) for f in archive.iterdir()}
    run(exact)
    assert fingerprints == {f.name: (f.stat().st_ino, f.stat().st_mtime_ns) for f in archive.iterdir()}
    assert not list((profile / "save-compat").glob(".pending-*"))


def test_standard_open(root):
    profile = root / "data" / PROFILE
    profile.mkdir(parents=True, mode=0o700)
    package = root / "install" / "save-compat" / "standard-base-v1"
    package.mkdir(parents=True)
    install = package.parents[1]
    launcher = install / "Wiffaltro"
    owner = install / "Wiffaltro.x86_64"
    subprocess.run([*FLAGS, Path(__file__).with_name("test_owner.c"), "-o", owner], check=True)
    child = root / "companion.c"
    child.write_text("""
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
    const char *expected = getenv("QA_EXPECTED_COMPAT_ROOT");
    const char *root = getenv("XDG_DATA_HOME");
    if (argc != 1 || !argv[0] || !expected || !root || strcmp(expected, root) ||
        fcntl(198, F_GETFD) != -1 || errno != EBADF) return 4;
    puts("standard companion received isolated data only");
    return 0;
}
""")
    old = package / "Wiffaltro"
    subprocess.run([*FLAGS, child, "-o", old], check=True)
    engine, pack = (package / f for f in ("Wiffaltro.x86_64", "Wiffaltro.pck"))
    engine.write_bytes(b"pinned engine fixture")
    pack.write_bytes(b"pinned pack fixture")
    digests = [hashlib.sha256(f.read_bytes()).hexdigest() for f in (engine, pack, old)]
    defines = [f'-DWIFFALTRO_STANDARD_{name}_SHA="{sha}"'
               for name, sha in zip(("ENGINE", "PACK", "LAUNCHER"), digests)]
    cur = TOOLS / "successor_career_linux_launcher.c"
    subprocess.run([*FLAGS, FEATURE, COMPAT, "-DWIFFALTRO_STANDARD_COMPAT_STAGE",
                    "-DWIFFALTRO_STANDARD_COMPAT_OPEN", *defines, cur, "-o", launcher, "-lcrypto"], check=True)
    archive_root = profile / "save-compat" / "standard-base-v1"
    archive = archive_root / PROFILE
    env = {**os.environ, "XDG_DATA_HOME": str(profile.parent),
           "QA_EXPECTED_COMPAT_ROOT": str(archive_root)}
    originals = {profile / NAME: b"current primary", profile / (NAME + ".bak"): b"current backup"}
    for f, body in originals.items():
        f.write_bytes(body)
        f.chmod(0o600)

    def run(arg, output=b"", held=True):
        command = [owner, launcher, arg] if held else [launcher, arg]
        result = subprocess.run(command, env=env, capture_output=True, check=False, timeout=5)
        assert result.returncode == (0 if output else 3), result
        assert result.stdout == output, result
        assert all(f.read_bytes() == b for f, b in originals.items())

    open_arg = "--standard-base-compat-open-v1"
    probe = "--standard-base-compat-open-check-v1"
    run(probe)
    archive.mkdir(parents=True, mode=0o700)
    archive_root.chmod(0o700)
    slots = {archive / NAME: b"staged primary", archive / (NAME + ".bak"): b"staged backup"}
    for f, b in slots.items():
        f.write_bytes(b)
        f.chmod(0o600)
    run(probe, held=False)
    run(open_arg, held=False)
    run(probe, b"standard compatibility package ready\n")
    run(open_arg, b"standard companion received isolated data only\n")
    stage = archive / (NAME + ".tmp")
    stage.write_bytes(b"interrupted archive write")
    stage.chmod(0o600)
    run(probe)
    run(open_arg)
    assert stage.read_bytes() == b"interrupted archive write"
    stage.unlink()
    pack.write_bytes(b"different pack fixture")
    run(probe)
    run(open_arg)
    pack.write_bytes(b"pinned pack fixture")
    run(probe, b"standard compatibility package ready\n")
    assert all(f.read_bytes() == b for f, b in slots.items())

if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as where:
        test(Path(where))
    with tempfile.TemporaryDirectory() as where:
        test_stage(Path(where))
    with tempfile.TemporaryDirectory() as where:
        test_standard_stage(Path(where))
    with tempfile.TemporaryDirectory() as where:
        test_standard_open(Path(where))
    print("Native compatibility dispatch: exact owner and fixed legacy package and atomic archive staging passed; refusal controls passed")
