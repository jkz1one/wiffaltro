"""Audit native Academy shop revisions against the exact paid opener."""
import copy
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, log, paid_archive, output = map(Path, sys.argv[1:5])
paid_zip_sha, mode, *previous_args = sys.argv[5:]
assert mode in ("first", "resolve")
assert profile.resolve().name.startswith("wiffaltro-academy-ancestry-qual.shop-academy-")
leaf = profile.resolve() / "WiffaltroCareerForwardQualification-v1"
assert stat.S_IMODE(leaf.stat().st_mode) == 0o700
names = ("wiffaltro-installed-career-v1.json", "wiffaltro-installed-career-v1.json.bak")

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def exact_archive(path, pin):
    assert digest(path.read_bytes()) == pin
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        return z.read(names[0])

def decode(raw):
    assert not re.search(rb"BEGIN [A-Z ]*PRIVATE KEY|AKIA[A-Z0-9]{16}|(?:/home/|/tmp/|/Users/)|"
                         rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", raw)
    header, checksum, body = raw.split(b"\n", 2)
    assert header == b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and digest(body).encode() == checksum
    doc = json.loads(body)
    assert doc["active"] == "ordinary" and doc["ordinary_state"]["ordinal"] == 3
    assert doc["ordinary"]["state"]["league_rules"]["league"] == "academy"
    assert doc["ordinary"]["state"]["league_rules"]["tier"] == 0
    assert doc["ordinary"]["state"]["round_index"] == 1 and len(doc["ordinary"]["state"]["results"]) == 3
    assert not doc["ordinary"]["physical"]["pending"]
    assert doc["common"]["aggregate"]["titles"] == {"0": True, "sponsorship:0": True}
    assert doc["common"]["aggregate"]["currency"] == 427
    return doc

marker = "ACADEMY_EARNED_SHOP_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|ACADEMY_EARNED_SHOP_FAIL|^ERROR:", lines, re.M)
passes = [json.loads(x[len(marker):]) for x in lines.splitlines() if x.startswith(marker)]
assert len(passes) == 1
seen = passes[0]
assert seen["mode"] == mode and seen["cash"] == 0 and seen["results"] == 3
assert seen["pending"] == (mode == "first")
raws = []
for name, pin in zip(names, (seen["primary"], seen["backup"])):
    f = leaf / name
    assert stat.S_ISREG(f.lstat().st_mode) and not f.stat().st_mode & 0o077
    value = f.read_bytes()
    assert digest(value) == pin
    raws.append(value)
assert all((leaf / name).read_bytes() == raw for name, raw in zip(names, raws))
paid = decode(exact_archive(paid_archive, paid_zip_sha))
now, prior = map(decode, raws)
for revision in (now, prior):
    assert {k: v for k, v in revision.items() if k != "ordinary"} == {k: v for k, v in paid.items() if k != "ordinary"}
    assert {k: v for k, v in revision["ordinary"].items() if k != "build"} == {k: v for k, v in paid["ordinary"].items() if k != "build"}
base, new, old = [doc["ordinary"]["build"] for doc in (paid, now, prior)]
assert new["bank"] == old["bank"]
a, b = base["bank"], new["bank"]
assert a["_state"]["cash"] == 12 and b["_state"]["cash"] == 0
assert {k:v for k,v in a["_state"].items() if k!="cash"} == {k:v for k,v in b["_state"].items() if k!="cash"}
assert b["_events"][:-1] == a["_events"] and b["_events"][-1]["op"] == "charge" and b["_events"][-1]["amount"] == 12
build, previous = new["build"], old["build"]
assert previous["_visit"]["pack_paid"] == build["_visit"]["pack_paid"] == 12
assert previous["_visit"]["cards"] == build["_visit"]["cards"]
assert build["_events"][:-1] == previous["_events"]
chosen = build["_events"][-1]
assert chosen["op"] == "pack_pick" and chosen["item"] in previous["_visit"]["cards"]
assert build["_visit"]["pack_picked"] == previous["_visit"]["pack_picked"] + [chosen["item"]] == seen["picked"]
assert len(set(seen["picked"])) == len(seen["picked"])
if mode == "first":
    assert not previous_args and not previous["_visit"]["pack_picked"]
    assert [x["op"] for x in previous["_events"][len(base["build"]["_events"]):]] == ["open","pack_open"]
    assert old["book"] == base["book"]
else:
    assert len(previous_args) == 2 and raws[1] == exact_archive(Path(previous_args[0]),previous_args[1])
    assert len(seen["picked"]) == 2
assert new["book"]["_events"][:-1] == old["book"]["_events"]
growth = new["book"]["_events"][-1]
assert growth["op"] == "stat" and growth["player"] == chosen["player"]
expected = copy.deepcopy(old["book"]["_players"])
expected[growth["player"]]["stats"][growth["target"]] += 1
assert expected == new["book"]["_players"]
with zipfile.ZipFile(output, "x", zipfile.ZIP_DEFLATED, compresslevel=7) as z:
    for name, raw in zip(names, raws):
        z.writestr(name, raw)
    z.writestr("SHA256SUMS","".join(digest(raw)+"  "+name+"\n" for name,raw in zip(names,raws)))
    z.writestr("README.txt",f"Isolated generated Linux Academy Shop QA ({mode}). One exact 12 Cash debit, authored selection, all three scores and predecessor records unchanged. No original saves or logs.\n")
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(name)==raw for name,raw in zip(names,raws))
print(json.dumps({**seen,"player":growth["player"],"stat":growth["target"],
    "zip_path":str(output),"zip_size":output.stat().st_size,"zip_sha":digest(output.read_bytes())}))
