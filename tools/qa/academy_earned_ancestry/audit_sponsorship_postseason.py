"""Check one real installed Sponsorship postseason boundary and exact predecessor."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, previous, log, output = map(Path, sys.argv[1:5])
stage, previous_sha = sys.argv[5:]
assert stage in {"missed", "semifinal", "final", "close"}
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
assert not profile.name.startswith("wiffaltro-academy-ancestry-qual.shop-")
names = ["wiffaltro-installed-career-v1.json", "wiffaltro-installed-career-v1.json.bak"]
leaf = profile / "WiffaltroCareerForwardQualification-v1"
assert stat.S_IMODE(leaf.stat().st_mode) == 0o700
for name in (names[0]+".tmp", names[0]+".backup-stage", "season-v1.json", "wiffaltro-common-career-v4.json"):
    assert not (leaf/name).exists()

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
    assert doc["active"] == "ordinary" and doc["ordinary_state"]["ordinal"] == 2
    arc = doc["ordinary_state"]["archive"]
    assert arc["sha256"] == sha(arc["source"].encode()) == "4e2bca566ba8e511d7cc25299c2106a10bcf271a91f08f9a687ae7965e40184b"
    rules = doc["ordinary"]["state"]["league_rules"]
    assert rules["league"] == "sponsorship" and rules["tier"] == 0
    return doc

def winner(row):
    assert row["away_runs"] != row["home_runs"]
    return int(row["away"] if row["away_runs"] > row["home_runs"] else row["home"])

marker = "SPONSOR_ANCESTRY_FRONTIER_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|SPONSOR_ANCESTRY_FAIL|^ERROR:", lines, re.M)
frontiers = [json.loads(line[len(marker):]) for line in lines.splitlines() if line.startswith(marker)]
assert len(frontiers) == 1
seen = frontiers[0]
assert seen["mode"] == ("close" if stage == "close" else "round")
raws = []
for name, key in zip(names, ("primary", "backup")):
    path = leaf / name
    mode = path.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode & 0o077
    raw = path.read_bytes()
    assert sha(raw) == seen[key]
    raws.append(raw)
assert sha(previous.read_bytes()) == previous_sha
with zipfile.ZipFile(previous) as z:
    assert z.testzip() is None
    old_raw = z.read(names[0])
old = decode(old_raw)
current, held = map(decode, raws)
a, b, c = [doc["ordinary"] for doc in (old, current, held)]
old_state, new_state = a["state"], b["state"]
prior, all_scores = old_state["results"], new_state["results"]
assert not b["physical"]["pending"] and not b["physical"]["needed"] and not seen["pending"]
assert b["physical"]["cursor"] == len(b["physical"]["reports"])
assert new_state["picks"] == old_state["picks"] == c["state"]["picks"] == seen["picks"]
assert new_state["round_index"] == 10 and seen["results"] == len(all_scores)
assert all_scores[:len(prior)] == prior
assert b["physical"]["reports"][:len(a["physical"]["reports"])] == a["physical"]["reports"]
assert new_state["player_results"][:len(old_state["player_results"])] == old_state["player_results"]
assert sorted(int(row["id"]) for row in all_scores) == list(range(len(all_scores)))
seeds = new_state["playoff_seeds"]
assert len(set(seeds)) == 4
champion = int(new_state["champion"])
wins = sum(winner(row) == 0 for row in all_scores[:30])
if stage == "missed":
    assert 0 not in seeds and len(prior) == 27 and len(all_scores) == 33 and champion > 0
elif stage == "semifinal":
    assert 0 in seeds and len(prior) == 30 and len(all_scores) in (32,33)
    semi = [r for r in all_scores[30:32] if 0 in (r["away"],r["home"])]
    assert len(semi) == 1 and seeds == old_state["playoff_seeds"]
    if winner(semi[0]) == 0:
        assert len(all_scores) == 32 and champion == -1 and new_state["final_fixture"]["id"] == 32
    else:
        assert len(all_scores) == 33 and champion == winner(all_scores[-1]) > 0
elif stage == "final":
    assert 0 in seeds and len(prior) == 32 and len(all_scores) == 33
    final = all_scores[-1]
    assert final["id"] == 32 and final["neutral"] is True and 0 in (final["away"],final["home"])
    assert champion == winner(final)
else:
    assert len(all_scores) == len(prior) == 33 and all_scores == prior and b["physical"] == a["physical"]
    assert raws[1] == old_raw
assert old["common"]["aggregate"]["titles"] == {"0": True}
award = None
if stage == "close":
    assert old["ordinary_state"]["status"] == "active" and current["ordinary_state"]["status"] == "closed"
    clip = current["ordinary_state"]["last_close"]
    receipt = clip["receipt"]
    final = all_scores[-1]
    finish = "champion" if champion == 0 else ("missed" if 0 not in seeds else ("runner_up" if 0 in (final["home"],final["away"]) else "semifinal"))
    is_title = finish == "champion"
    finish_award = {"missed":35, "semifinal":65, "runner_up":95, "champion":180}[finish]
    record_bonus, bonus = 15*wins//10, 25 if is_title else 0
    award = finish_award + record_bonus + bonus
    assert receipt == dict(version=1,finish=finish,wins=wins,finish_award=finish_award,record_bonus=record_bonus,first_bonus=bonus,total=award)
    assert clip["league"] == "sponsorship" and clip["tier"] == 0 and clip["reason"] == "complete" and clip["first_title"] is True
    fold = current["common"]["last_fold"]
    assert fold["receipt"] == receipt and fold["source"] == clip["session_sha256"] and fold["ordinal"] == 2
    titles = {"0":True, "sponsorship:0":True} if is_title else {"0":True}
    assert current["common"]["aggregate"]["titles"] == titles == seen["titles"]
    assert current["common"]["aggregate"]["currency"] == old["common"]["aggregate"]["currency"]+award == seen["credits"]
else:
    assert current["ordinary_state"]["status"] == "active" and current["common"] == old["common"] == held["common"]
    assert c["state"]["results"] == prior and c["physical"]["pending"] and seen["titles"] == {"0":True}
banks = {"0": b["build"]["bank"]["_state"]}
banks.update({key: club["build"]["bank"]["_state"] for key,club in b["opponents"]["clubs"].items()})
for key, ledger in banks.items():
    team = int(key)
    assert ledger["rewards"] == {str(int(row["id"])):winner(row)==team for row in all_scores if team in (row["away"],row["home"])}, key
assert sum(len(bank["rewards"]) for bank in banks.values()) == 2*len(all_scores)
assert banks["0"]["cash"] == seen["cash"]
scores = [[int(row[k]) for k in ("id","away_runs","home_runs")] for row in all_scores[30:]]
with zipfile.ZipFile(output,"x",zipfile.ZIP_DEFLATED,compresslevel=7) as z:
    for name,raw in zip(names,raws):
        z.writestr(name,raw)
    z.writestr("SHA256SUMS","".join(sha(raw)+"  "+name+"\n" for name,raw in zip(names,raws)))
    z.writestr("README.txt",f"Generated isolated installed Linux Sponsorship Base {stage}. Genuine postseason scores {scores}, manager regular wins {wins}, champion {champion}, close award {award}. Exact two native save revisions; not original player data.\n")
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(name)==raw for name,raw in zip(names,raws))
print(json.dumps(dict(stage=stage,scores=scores,wins=wins,champion=champion,award=award,cash=seen["cash"],
                      primary=seen["primary"],backup=seen["backup"],zip_path=str(output),
                      zip_size=output.stat().st_size,zip_sha=sha(output.read_bytes()))))
