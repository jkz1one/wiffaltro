"""Validate both exact predecessor pages of a genuinely earned installed transition."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, predecessor_zip, log, output = map(Path, sys.argv[1:5])
zip_sha, destination = sys.argv[5:]
assert destination in ("academy", "sponsor-d1")
d1 = destination == "sponsor-d1"
league = "sponsorship" if d1 else "academy"
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
assert not profile.name.startswith("wiffaltro-academy-ancestry-qual.shop-")
root = profile / "WiffaltroCareerForwardQualification-v1"
assert stat.S_IMODE(root.stat().st_mode) == 0o700
names = ("wiffaltro-installed-career-v1.json", "wiffaltro-installed-career-v1.json.bak")
titles = {"0": True, "sponsorship:0": True}

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def private(raw):
    assert not re.search(
        rb"BEGIN [A-Z ]*PRIVATE KEY|AKIA[A-Z0-9]{16}|(?:/home/|/tmp/|/Users/)|"
        rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", raw
    )

def decode(raw):
    private(raw)
    head, digest, body = raw.split(b"\n", 2)
    assert head == b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and sha(body).encode() == digest
    doc = json.loads(body)
    assert doc["active"] == "ordinary" and doc["common"]["aggregate"]["titles"] == titles
    return doc, body

marker = "EARNED_SPONSOR_TRANSITION_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|EARNED_SPONSOR_TRANSITION_FAIL|^ERROR:", lines, re.M)
seen = [json.loads(line[len(marker):]) for line in lines.splitlines() if line.startswith(marker)]
assert len(seen) == 1
seen = seen[0]
assert seen["mode"] == destination and seen["league"] == league and seen["tier"] == int(d1)
assert seen["titles"] == titles
assert sha(predecessor_zip.read_bytes()) == zip_sha
with zipfile.ZipFile(predecessor_zip) as z:
    assert z.testzip() is None
    sponsor_raw = z.read(names[0])
sponsor, sponsor_body = decode(sponsor_raw)
prior_ordinary = sponsor["ordinary_state"]
assert prior_ordinary["ordinal"] == 2 and prior_ordinary["status"] == "closed"
assert prior_ordinary["last_close"]["league"] == "sponsorship"
assert prior_ordinary["last_close"]["tier"] == 0 and prior_ordinary["last_close"]["receipt"]["finish"] == "champion"
assert sponsor["ordinary"]["state"]["champion"] == 0 and len(sponsor["ordinary"]["state"]["results"]) == 33
standard = prior_ordinary["archive"]
assert sha(standard["source"].encode()) == standard["sha256"] == "4e2bca566ba8e511d7cc25299c2106a10bcf271a91f08f9a687ae7965e40184b"
standard_doc = json.loads(standard["source"])
assert standard_doc["ordinary_state"]["ordinal"] == 1 and standard_doc["ordinary_state"]["status"] == "closed"
assert standard_doc["ordinary"]["state"]["champion"] == 0 and len(standard_doc["ordinary"]["state"]["results"]) == 33
raws = []
for i, name in enumerate(names):
    path = root / name
    mode = path.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode & 0o077
    raw = path.read_bytes()
    assert sha(raw) == seen[("primary","backup")[i]]
    doc, _ = decode(raw)
    state = doc["ordinary_state"]
    assert state["ordinal"] == 3 and state["status"] == "active"
    assert state["lineage"] == prior_ordinary["lineage"] and not state["last_close"] and not state["proposal"]
    assert doc["common"] == sponsor["common"] and doc["common"]["aggregate"]["currency"] == seen["credits"]
    arc = state["archive"]
    assert arc["kind"] == ("common-sponsorship-champion-to-d1-predecessors-v1" if d1
                            else "common-sponsorship-champion-to-academy-predecessors-v1")
    first, second = arc["entries"]
    assert first == standard and second["kind"] == "common-ordinary-second-fragments-v1"
    assert second["sha256"] == sha(sponsor_body)
    before, after = second["prefix"].encode(), second["suffix"].encode()
    assert before and after and sponsor_body.startswith(before) and sponsor_body.endswith(after)
    literal = sponsor_body[len(before):-len(after)]
    assert json.loads(literal) == standard["source"]
    transit = state["last_transition"]
    assert transit["from"] == 2 and transit["to"] == 3 and transit["league"] == league
    assert transit["source"] == prior_ordinary["last_close"]["session_sha256"]
    assert transit["basis"]["archive_origin"]["ordered_sha256"] == [first["sha256"],second["sha256"]]
    season = doc["ordinary"]
    assert season["state"]["league_rules"]["league"] == league
    assert season["state"]["league_rules"]["tier"] == int(d1)
    assert season["state"]["picks"] == (seen["picks"] if i == 0 else seen["picks"][:3])
    assert len(seen["picks"]) == 4 and not season["state"]["results"] and not season["physical"]["pending"]
    assert season["build"]["bank"]["_state"]["cash"] == 0
    raws.append(raw)
with zipfile.ZipFile(output, "x", zipfile.ZIP_DEFLATED, compresslevel=7) as z:
    for name, raw in zip(names, raws):
        z.writestr(name, raw)
    z.writestr("SHA256SUMS","".join(sha(raw)+"  "+name+"\n" for name,raw in zip(names,raws)))
    z.writestr("README.txt",f"Generated installed Linux QA only: earned {destination} admits exactly the archived Standard and Sponsorship champions (33 scores each), both already earned titles, retained Club Credits and zero starting Season Cash. Two exact slot revisions. No original player data.\n")
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(name)==raw for name,raw in zip(names,raws))
print(json.dumps(dict(mode=destination,picks=seen["picks"],credits=seen["credits"],primary=seen["primary"],backup=seen["backup"],zip_path=str(output),zip_size=output.stat().st_size,zip_sha=sha(output.read_bytes()))))
