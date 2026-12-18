"""Preserve an exact generated pending managed postseason round, without advancing it."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, output, previous, old_digest, primary_pin, backup_pin, number = sys.argv[1:]
profile, output, previous = map(Path, (profile, output, previous))
stage = number
assert stage in {"semifinal", "final"}
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.shop-academy-")
leaf = profile / "WiffaltroCareerForwardQualification-v1"
assert stat.S_IMODE(leaf.stat().st_mode) == 0o700
names = ["wiffaltro-installed-career-v1.json", "wiffaltro-installed-career-v1.json.bak"]

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def decode(raw):
    assert not re.search(
        rb"BEGIN [A-Z ]*PRIVATE KEY|AKIA[A-Z0-9]{16}|(?:/home/|/tmp/|/Users/)|"
        rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", raw
    )
    head, digest, body = raw.split(b"\n", 2)
    assert head == b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and sha(body).encode() == digest
    doc = json.loads(body)
    archive = doc["ordinary_state"]["archive"]
    assert archive["kind"] == "common-sponsorship-champion-to-academy-predecessors-v1"
    first, second = archive["entries"]
    assert first["sha256"] == sha(first["source"].encode()) == "4e2bca566ba8e511d7cc25299c2106a10bcf271a91f08f9a687ae7965e40184b"
    assert second["kind"] == "common-ordinary-second-fragments-v1"
    assert doc["active"] == "ordinary" and doc["ordinary_state"]["ordinal"] == 3
    assert doc["common"]["aggregate"]["titles"] == {"0": True, "sponsorship:0": True}
    assert doc["common"]["aggregate"]["currency"] == 427
    state = doc["ordinary"]["state"]
    assert state["league_rules"]["league"] == "academy" and state["league_rules"]["tier"] == 0
    assert state["round_index"] == 10
    return doc

def score(row):
    fixture, report = row["fixture"], row["report"]["physical"]
    return [int(fixture), int(report["away_runs"]), int(report["home_runs"])]

pins = [primary_pin, backup_pin]
raws = []
for name, pin in zip(names, pins):
    path = leaf / name
    mode = path.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode & 0o077
    raw = path.read_bytes()
    assert sha(raw) == pin
    raws.append(raw)
assert all((leaf / name).read_bytes() == raw for name, raw in zip(names, raws))
assert sha(previous.read_bytes()) == old_digest
with zipfile.ZipFile(previous) as z:
    assert z.testzip() is None
    old_raw = z.read(names[0])
prior = decode(old_raw)
assert not prior["ordinary"]["physical"]["pending"]
now, before = map(decode, raws)
for doc in (now, before):
    assert doc["common"] == prior["common"]
    assert doc["ordinary_state"] == prior["ordinary_state"]
    a, b = doc["ordinary"], prior["ordinary"]
    for key in ("state", "build", "opponents", "ownership", "career"):
        assert a[key] == b[key], key
    assert {k: v for k, v in a["physical"].items() if k != "pending"} == {k: v for k, v in b["physical"].items() if k != "pending"}
old = prior["ordinary"]["state"]
assert len(old["results"]) == (30 if stage == "semifinal" else 32)
if stage == "semifinal":
    ready = next(f for f in old["semifinals"] if 0 in (f["away"],f["home"]))
    allowed = [61-int(ready["id"]),32]
else:
    ready = old["final_fixture"]
    assert 0 in (ready["away"],ready["home"])
    allowed = []
current = now["ordinary"]["physical"]["pending"]
previous_pending = before["ordinary"]["physical"]["pending"]
human = [int(x) for x in current["human"][:3]]
reports = current["reports"]
if stage == "semifinal" and len(reports) == 2:
    yard_won = (human[1] > human[2]) == (ready["away"] == 0)
    assert not yard_won
assert human[0] == ready["id"] and human[1] != human[2] and 0 <= len(reports) <= len(allowed)
if not reports:
    assert not previous_pending and raws[1] == old_raw
else:
    assert current["human"] == previous_pending["human"]
    assert reports[:-1] == previous_pending["reports"]
    for i, row in enumerate(reports):
        match = score(row)
        assert match[0] == allowed[i] and match[1] != match[2]
description = (
    f"Generated isolated Linux Academy Base QA. Exact unpaid {stage}, "
    f"managed score {human[1]}–{human[2]}, CPU report count {len(reports)}, previous revision included. "
    "All previous scores, reward journals and earned Standard and Sponsorship ancestry are unchanged. "
    "No original saves, caches or auth keys.\n"
)
with zipfile.ZipFile(output, "x", zipfile.ZIP_DEFLATED, compresslevel=7) as z:
    for name, raw in zip(names, raws):
        z.writestr(name, raw)
    z.writestr("SHA256SUMS", "".join(f"{pin}  {name}\n" for name, pin in zip(names, pins)))
    z.writestr("README.txt", description)
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(name) == raw for name, raw in zip(names, raws))
print(json.dumps(dict(stage=stage, human=human, reports=list(map(score, reports)), primary=primary_pin,
                      backup=backup_pin, zip_path=str(output), zip_size=output.stat().st_size,
                      zip_sha=sha(output.read_bytes()))))
