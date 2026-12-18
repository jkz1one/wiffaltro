"""Audit native installed Standard semifinal, final, or Close in isolated QA."""
import hashlib, json, re, stat, sys, zipfile
from pathlib import Path

profile, previous, log, output = map(Path, sys.argv[1:5])
stage = sys.argv[5]
assert stage in {"semifinal","final","close"}
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
slot_name, backup_name = "wiffaltro-installed-career-v1.json","wiffaltro-installed-career-v1.json.bak"
leaf = profile / "WiffaltroCareerForwardQualification-v1"
assert not any((leaf / name).exists() for name in (slot_name+".tmp", slot_name+".backup-stage", "wiffaltro-common-career-v4.json","season-v1.json"))

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def decode(raw):
    header, body_sha, body = raw.split(b"\n", 2)
    assert header == b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and body_sha.decode() == digest(body)
    doc = json.loads(body)
    assert doc["active"] == "ordinary" and doc["ordinary"]["state"]["season_seed"] == 61153
    assert doc["ordinary_state"]["ordinal"] == 1
    return doc

def winner(row):
    assert row["away_runs"] != row["home_runs"]
    return int(row["away"] if row["away_runs"] > row["home_runs"] else row["home"])

marker = "ACADEMY_ANCESTRY_FRONTIER_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|ACADEMY_ANCESTRY_FAIL|^ERROR:", lines, re.M)
frontiers = [json.loads(line[len(marker):]) for line in lines.splitlines() if line.startswith(marker)]
assert len(frontiers) == 1 and frontiers[0]["mode"] == ("close" if stage=="close" else "round")
seen = frontiers[0]
raws = []
for name, field in [(slot_name, "primary"), (backup_name,"backup")]:
    p = leaf / name
    mode = p.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode & 0o077
    raw = p.read_bytes()
    assert digest(raw) == seen[field]
    for pattern in (rb"BEGIN [A-Z ]*PRIVATE KEY", rb"AKIA[A-Z0-9]{16}",
                    rb"(?:/home/|/tmp/|/Users/)", rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"):
        assert not re.search(pattern,raw)
    raws.append(raw)
with zipfile.ZipFile(previous) as pack:
    assert pack.testzip() is None
    previous_raw = pack.read(slot_name)
old = decode(previous_raw)
current, unpaid = map(decode, raws)
a,b,c = [x["ordinary"] for x in (old,current,unpaid)]
old_state,new_state = a["state"],b["state"]
before,after = old_state["results"],new_state["results"]
assert not b["physical"]["pending"] and not seen["pending"] and not b["physical"]["needed"]
assert b["physical"]["cursor"] == len(b["physical"]["reports"])
assert seen["results"] == len(after) and seen["ordinal"]==1
assert new_state["picks"] == old_state["picks"] == c["state"]["picks"]
assert after[:len(before)] == before and new_state["playoff_seeds"]==old_state["playoff_seeds"]
assert b["physical"]["reports"][:len(a["physical"]["reports"])] == a["physical"]["reports"]
assert new_state["player_results"][:len(old_state["player_results"])] == old_state["player_results"]
assert 0 in new_state["playoff_seeds"] and new_state["round_index"]==10
wins = sum(winner(r)==0 for r in after[:30])
assert wins==7
champion = int(new_state["champion"])
if stage=="semifinal":
    assert len(before)==30 and len(after) in (32,33)
    assert sorted(int(row["id"]) for row in after[30:])==list(range(30,len(after)))
    controlled=next(row for row in after[30:] if row["id"]==30)
    assert controlled["home"]==0
    if winner(controlled)==0: assert len(after)==32 and champion==-1 and new_state["final_fixture"]["id"]==32
    else: assert len(after)==33 and champion>0
elif stage=="final":
    assert len(before)==32 and len(after)==33
    final=after[-1]
    assert final["id"]==32 and final["neutral"]==True and 0 in (final["home"],final["away"])
    assert champion==winner(final)
else:
    assert len(after)==len(before)==33 and after==before and b["physical"]==a["physical"]
    assert raws[1]==previous_raw
if stage=="close":
    status=current["ordinary_state"]["last_close"]
    receipt=status["receipt"]
    assert current["ordinary_state"]["status"]=="closed" and old["ordinary_state"]["status"]=="active"
    assert receipt["finish"] in {"champion","runner_up","semifinal"}
    title=champion==0
    assert title==(receipt["finish"]=="champion")
    assert current["common"]["aggregate"]["titles"]==({"0":True} if title else {})
    extra={"champion":180,"runner_up":95,"semifinal":65}[receipt["finish"]]+15*wins//10+(25 if title else 0)
    assert receipt["total"]==extra and current["common"]["aggregate"]["currency"]==old["common"]["aggregate"]["currency"]+extra
    assert current["common"]["last_fold"]["receipt"]==receipt
else:
    assert current["ordinary_state"]["status"]=="active" and current["common"]==old["common"]==unpaid["common"]
    assert c["state"]["results"]==before and c["physical"]["pending"]
    assert seen["titles"]=={}
    extra=None
banks={"0":b["build"]["bank"]["_state"]}
banks.update({key:club["build"]["bank"]["_state"] for key,club in b["opponents"]["clubs"].items()})
for key,ledger in banks.items():
    team=int(key)
    assert ledger["rewards"]=={str(int(row["id"])):winner(row)==team for row in after if team in (row["away"],row["home"])}, key
assert sum(len(bank["rewards"]) for bank in banks.values())==2*len(after)
assert banks["0"]["cash"]==seen["cash"]
scores=[[int(row["id"]),int(row["away_runs"]),int(row["home_runs"])] for row in after[30:]]
readme=(f"Generated installed Standard Base QA seed 61153, {stage}. 7-3 regular season. "
    f"Native postseason scores {scores}, champion {champion}, Season Cash {seen['cash']}, Club Credits award {extra}. "
    "Exact primary and exact preceding backup; no original player save.\n")
with zipfile.ZipFile(output,"x",zipfile.ZIP_DEFLATED,compresslevel=9) as pack:
    for name,raw in zip([slot_name,backup_name],raws):
        pack.writestr(name,raw)
    pack.writestr("SHA256SUMS","".join(digest(raw)+"  "+name+"\n" for name,raw in zip([slot_name,backup_name],raws)))
    pack.writestr("README.txt",readme)
with zipfile.ZipFile(output) as pack:
    assert pack.testzip() is None
    assert all(pack.read(name)==raw for name,raw in zip([slot_name,backup_name],raws))
print("POST_AUDIT "+json.dumps({"stage":stage,"scores":scores,"cash":seen["cash"],"champion":champion,"credit_award":extra,
      "primary":seen["primary"],"backup":seen["backup"],"zip_size":output.stat().st_size,"zip_sha":digest(output.read_bytes()),"zip_path":str(output)}))
