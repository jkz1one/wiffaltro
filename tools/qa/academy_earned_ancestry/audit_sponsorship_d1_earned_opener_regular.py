"""Audit one generated installed Sponsorship D1 regular round without editing the slot."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, previous, log, output = map(Path, sys.argv[1:5])
assert len(sys.argv) == 6
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.sponsor-d1.")
slot_name = "wiffaltro-installed-career-v1.json"
backup_name = slot_name + ".bak"
leaf = profile / "WiffaltroCareerForwardQualification-v1"
assert not any((leaf / (slot_name + suffix)).exists() for suffix in [".tmp", ".backup-stage"])
assert not any((leaf / name).exists() for name in ["wiffaltro-common-career-v4.json", "season-v1.json"])

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def decode(raw):
    header, body_sha, body = raw.split(b"\n", 2)
    assert header == b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1"
    assert body_sha.decode() == digest(body)
    doc = json.loads(body)
    assert doc["active"] == "ordinary" and doc["ordinary"]["state"]["league_rules"].get("league") == "sponsorship"
    assert doc["ordinary"]["state"]["league_rules"].get("tier")==1
    assert doc["ordinary_state"]["ordinal"] == 3 and doc["ordinary_state"]["status"] == "active"
    assert doc["common"]["aggregate"]["titles"] == {"0": True, "sponsorship:0": True}
    assert doc["common"]["aggregate"]["currency"]==427
    arc=doc["ordinary_state"]["archive"]
    assert arc["kind"] == "common-sponsorship-champion-to-d1-predecessors-v1"
    first, second = arc["entries"]
    assert second["kind"] == "common-ordinary-second-fragments-v1"
    assert first["sha256"]==digest(first["source"].encode())=="4e2bca566ba8e511d7cc25299c2106a10bcf271a91f08f9a687ae7965e40184b"
    return doc

def safe(raw):
    for pattern in (rb"BEGIN [A-Z ]*PRIVATE KEY", rb"AKIA[A-Z0-9]{16}",
                    rb"(?:/home/|/tmp/|/Users/)", rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"):
        assert not re.search(pattern, raw)

marker = "SPONSOR_D1_EARNED_FRONTIER_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|SPONSOR_D1_EARNED_FAIL|^ERROR:", lines, re.M)
frontiers = [json.loads(line[len(marker):]) for line in lines.splitlines() if line.startswith(marker)]
assert len(frontiers) == 1 and frontiers[0]["mode"] == "round"
seen = frontiers[0]
raws = []
for name, field in [(slot_name, "primary"), (backup_name, "backup")]:
    f = leaf / name
    mode = f.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode & 0o077
    raw = f.read_bytes()
    assert digest(raw) == seen[field]
    safe(raw)
    raws.append(raw)
assert digest(previous.read_bytes()) == sys.argv[5]
with zipfile.ZipFile(previous) as pack:
    assert pack.testzip() is None
    old = decode(pack.read(slot_name))
current, unpaid = map(decode, raws)
a,b,c = [x["ordinary"] for x in (old,current,unpaid)]
assert b["state"]["results"][:-3] == a["state"]["results"] == c["state"]["results"]
assert b["state"]["player_results"][:-1] == a["state"]["player_results"]
assert b["physical"]["reports"][:-2] == a["physical"]["reports"]
assert b["state"]["picks"] == a["state"]["picks"] == c["state"]["picks"]
assert current["common"] == old["common"] == unpaid["common"]
assert current["ordinary_state"] == old["ordinary_state"] == unpaid["ordinary_state"]
assert a["state"]["round_index"] == 0 and not a["state"]["results"]
initial_pending = a["physical"]["pending"]
settlement_pending = c["physical"]["pending"]
assert initial_pending and settlement_pending
assert initial_pending["human"] == settlement_pending["human"]
assert len(settlement_pending["reports"]) == 2
assert a["build"]["bank"]["_state"]["cash"] == c["build"]["bank"]["_state"]["cash"] == 0
assert not b["physical"]["pending"] and not b["physical"]["needed"] and c["physical"]["pending"]
assert b["physical"]["cursor"] == len(b["physical"]["reports"]) and b["state"]["round_index"] == a["state"]["round_index"]+1
scores = b["state"]["results"]
by_fixture = {int(x["id"]): [int(x["away_runs"]), int(x["home_runs"])] for x in scores}
assert set(by_fixture) == {0, 1, 2}
assert by_fixture[0] == [int(x) for x in initial_pending["human"][1:3]]
for row in settlement_pending["reports"]:
    runs = row["report"]["physical"]
    assert by_fixture[int(row["fixture"])] == [int(runs["away_runs"]), int(runs["home_runs"])]
assert seen["results"] == len(scores) and seen["titles"]=={"0": True, "sponsorship:0": True} and seen["credits"]==427 and not seen["pending"]
banks = {"0":b["build"]["bank"]["_state"]}
for key, club in b["opponents"]["clubs"].items():
    banks[key] = club["build"]["bank"]["_state"]
for key, ledger in banks.items():
    wins = {}
    team = int(key)
    for match in scores:
        away, home = int(match["away"]), int(match["home"])
        if team not in (away,home):
            continue
        aw, hw = match["away_runs"],match["home_runs"]
        assert aw != hw
        wins[str(int(match["id"]))] = team == (away if aw > hw else home)
    assert wins == ledger["rewards"], key
assert sum(len(x["rewards"]) for x in banks.values()) == 2*len(scores)
assert banks["0"]["cash"] == seen["cash"]
assert not output.exists()
readme = (
    f"Earned isolated installed Sponsorship D1 Base QA, Round {int(b['state']['round_index'])}. "
    f"Preserves all {len(scores)} actual scores and {seen['cash']} Season Cash, and exactly one award per club per played game. "
    "Banked Standard and Sponsorship Base titles and exact predecessor pages are unchanged. No additional title. Exact prior unpaid backup. Generated test saves only.\n"
)
with zipfile.ZipFile(output,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as pack:
    for name, raw in zip([slot_name,backup_name],raws):
        pack.writestr(name,raw)
    pack.writestr("SHA256SUMS", "".join(digest(raw)+"  "+name+"\n" for name,raw in zip([slot_name,backup_name],raws)))
    pack.writestr("README.txt",readme)
with zipfile.ZipFile(output) as pack:
    assert pack.testzip() is None
    assert all(pack.read(name)==raw for name,raw in zip([slot_name,backup_name],raws))
last = scores[-3:]
print("ROUND_AUDIT "+json.dumps({"round":int(b["state"]["round_index"]),
    "scores":[[int(r["id"]),int(r["away_runs"]),int(r["home_runs"])] for r in last],
    "cash":int(seen["cash"]),"primary":seen["primary"],"backup":seen["backup"],
    "zip_size":output.stat().st_size,"zip_sha":digest(output.read_bytes()),"zip_path":str(output)}))
