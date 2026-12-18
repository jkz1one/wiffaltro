"""Verify exact generated Academy Close, receipt, and preserved career; no writes to the slot."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, previous, process_log, output = map(Path, sys.argv[1:5])
prev_sha = sys.argv[5]
assert len(sys.argv) == 6 and profile.resolve().name.startswith("wiffaltro-academy-ancestry-qual.shop-academy-")
directory = profile / "WiffaltroCareerForwardQualification-v1"
name = "wiffaltro-installed-career-v1.json"
names = [name, name + ".bak"]
assert stat.S_IMODE(directory.stat().st_mode) == 0o700
assert not any((directory/f).exists() for f in [name+".tmp",name+".backup-stage","season-v1.json","wiffaltro-common-career-v4.json"])

def sha(data):
    return hashlib.sha256(data).hexdigest()

def doc(data):
    assert not re.search(rb"-----BEGIN [A-Z ]+PRIVATE KEY-----|(?:AKIA[A-Z0-9]{16}|ghp_[A-Za-z0-9]{36})|(?:/Users/|/home/|/tmp/)|[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}",data)
    head, mark, body = data.split(b"\n",2)
    assert head==b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and mark.decode()==sha(body)
    value=json.loads(body)
    assert value["active"]=="ordinary"
    assert value["ordinary_state"]["ordinal"]==3
    rules=value["ordinary"]["state"]["league_rules"]
    assert (rules["league"],rules["tier"])==("academy",0)
    return value

log=process_log.read_text(encoding="utf8")
assert not re.search(r"^ACADEMY_CLOSE_FAIL|SCRIPT ERROR|^ERROR:",log,re.M)
marker="ACADEMY_CLOSE_PASS "
[seen]=[json.loads(row[len(marker):]) for row in log.splitlines() if row.startswith(marker)]
assert seen["mode"]=="close"
raws=[]
for member, pin in zip(names,["primary","backup"]):
    file=directory/member
    mode=file.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode&0o077
    raw=file.read_bytes()
    assert sha(raw)==seen[pin]
    raws.append(raw)
assert sha(previous.read_bytes())==prev_sha
with zipfile.ZipFile(previous) as z:
    assert z.testzip() is None and raws[1]==z.read(name)
closed, prior=map(doc,raws)
old,new=prior["ordinary"],closed["ordinary"]
state=new["state"]
scores=state["results"]
assert state["round_index"]==10 and len(scores)==seen["scores"]==33
assert old["state"]==state and old["physical"]==new["physical"]
assert old["build"]==new["build"] and old["opponents"]==new["opponents"]
assert old["build"]["bank"]["_state"]["cash"]==seen["cash"]==138
assert not new["physical"]["pending"] and not new["physical"]["needed"] and not new["physical"]["error"]
assert new["physical"]["cursor"]==len(new["physical"]["reports"])==22
assert closed["ordinary_state"]["archive"]==prior["ordinary_state"]["archive"]
assert prior["ordinary_state"]["status"]=="active" and closed["ordinary_state"]["status"]=="closed"
assert [int(row["id"]) for row in scores]==list(range(33))

def winner(row):
    assert row["away_runs"]!=row["home_runs"]
    return int(row["away"] if row["away_runs"]>row["home_runs"] else row["home"])

wins=sum(winner(row)==0 for row in scores[:30])
assert wins==3 and state["playoff_seeds"].index(0)==3
assert winner(scores[30])!=0 and 0 in (scores[30]["away"],scores[30]["home"])
assert winner(scores[-1])==state["champion"]==5 and 0 not in (scores[-1]["away"],scores[-1]["home"])
record=closed["ordinary_state"]["last_close"]
assert (record["league"],record["tier"],record["reason"])==("academy",0,"complete")
award=65+15*wins//10
receipt=dict(version=1,finish="semifinal",wins=wins,finish_award=65,record_bonus=15*wins//10,first_bonus=0,total=award)
assert seen["receipt"]==record["receipt"]==receipt
before=prior["common"]["aggregate"]
after=closed["common"]["aggregate"]
assert before["titles"]==after["titles"]==seen["titles"]=={"0":True,"sponsorship:0":True}
assert before["currency"]==427 and after["currency"]==seen["credits"]==427+award
assert seen["d1_available"] is False
fold=closed["common"]["last_fold"]
assert fold["receipt"]==receipt and fold["source"]==record["session_sha256"] and fold["ordinal"]==3
assert closed["common"]["sequence"]==prior["common"]["sequence"]+1==3
assert after["closed"]==before["closed"]+1==3
with zipfile.ZipFile(output,"x",zipfile.ZIP_DEFLATED,compresslevel=7) as z:
    for member,raw in zip(names,raws):
        z.writestr(member,raw)
    z.writestr("SHA256SUMS","".join(f"{sha(raw)}  {member}\n" for member,raw in zip(names,raws)))
    z.writestr("README.txt",f"Generated installed Linux QA. Academy Base ended as semifinalist, all 33 scores held unchanged, {award} Club Credits applied once, no title or D1. Exact prior paid save included. No original saves, raw logs, caches or keys.\n")
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(member)==raw for member,raw in zip(names,raws))
assert all((directory/member).read_bytes()==raw for member,raw in zip(names,raws))
print(json.dumps(dict(primary=seen["primary"],backup=seen["backup"],award=award,credits=seen["credits"],scores=seen["scores"],cash=seen["cash"],zip_path=str(output),zip_size=output.stat().st_size,zip_sha=sha(output.read_bytes()))))
