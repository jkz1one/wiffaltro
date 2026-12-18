"""Check one real installed Sponsorship postseason boundary and exact predecessor."""
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path

profile, previous, log, output = map(Path, sys.argv[1:5])
stage, previous_sha, held_sha = sys.argv[5:]
assert stage in {"semifinal", "final"}
assert len(sys.argv) == 8
profile = profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.shop-academy-")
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
    assert doc["active"] == "ordinary" and doc["ordinary_state"]["ordinal"] == 3
    arc = doc["ordinary_state"]["archive"]
    assert arc["kind"] == "common-sponsorship-champion-to-academy-predecessors-v1"
    first, second = arc["entries"]
    assert first["sha256"] == sha(first["source"].encode()) == "4e2bca566ba8e511d7cc25299c2106a10bcf271a91f08f9a687ae7965e40184b"
    assert second["kind"] == "common-ordinary-second-fragments-v1"
    rules = doc["ordinary"]["state"]["league_rules"]
    assert rules["league"] == "academy" and rules["tier"] == 0
    return doc

def winner(row):
    assert row["away_runs"] != row["home_runs"]
    return int(row["away"] if row["away_runs"] > row["home_runs"] else row["home"])

marker = "ACADEMY_EARNED_FRONTIER_PASS "
lines = log.read_text()
assert not re.search(r"SCRIPT ERROR|ACADEMY_EARNED_FAIL|^ERROR:", lines, re.M)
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
assert sha(raws[1]) == held_sha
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
if stage == "semifinal":
    assert 0 in seeds and len(prior) == 30 and len(all_scores) in (32,33)
    semi = [r for r in all_scores[30:32] if 0 in (r["away"],r["home"])]
    assert len(semi) == 1 and seeds == old_state["playoff_seeds"]
    if winner(semi[0]) == 0:
        assert len(all_scores) == 32 and champion == -1 and new_state["final_fixture"]["id"] == 32
    else:
        assert len(all_scores) == 33 and champion == winner(all_scores[-1]) > 0
else:
    assert 0 in seeds and len(prior) == 32 and len(all_scores) == 33
    final = all_scores[-1]
    assert final["id"] == 32 and final["neutral"] is True and 0 in (final["away"],final["home"])
    assert champion == winner(final)
assert old["common"]["aggregate"]["titles"] == {"0": True, "sponsorship:0": True}
assert old["common"]["aggregate"]["currency"] == 427
assert current["ordinary_state"]["status"] == "active" and current["common"] == old["common"] == held["common"]
assert c["state"]["results"] == prior and c["physical"]["pending"] and seen["titles"] == {"0":True, "sponsorship:0":True}
award = None
assert current["ordinary_state"] == old["ordinary_state"] == held["ordinary_state"]
prior_book, current_book, held_book = [page["build"]["book"] for page in (a,b,c)]
assert prior_book == held_book
assert {k:v for k,v in prior_book.items() if k != "_exotic_current"} == {k:v for k,v in current_book.items() if k != "_exotic_current"}
assert prior_book["_players"]["player.indy_shaw"]["stats"]["power"] == 2
assert any(x.get("target") == "pitching" and x.get("player") == "player.indy_shaw" for x in prior_book["_events"])
unpaid = c["physical"]["pending"]
by_id = {int(row["id"]): row for row in all_scores}
managed = by_id[int(unpaid["human"][0])]
assert 0 in (managed["away"],managed["home"])
assert [int(managed[k]) for k in ("id","away_runs","home_runs")] == list(map(int,unpaid["human"][:3]))
assert set(int(x["fixture"]) for x in unpaid["reports"]) == {int(x["id"]) for x in all_scores[len(prior):]} - {int(managed["id"])}
for report in unpaid["reports"]:
    row = by_id[int(report["fixture"])]
    phys = report["report"]["physical"]
    assert [int(row[k]) for k in ("away_runs","home_runs")] == [int(phys[k]) for k in ("away_runs","home_runs")]
if stage == "semifinal":
    for i, expected in enumerate(old_state["semifinals"]):
        actual = by_id[30 + i]
        assert [actual[k] for k in ("id","home","away")] == [expected[k] for k in ("id","home","away")]
if len(all_scores)==33:
    winners = sorted((winner(by_id[30]),winner(by_id[31])),key=seeds.index)
    final = by_id[32]
    assert [final["home"],final["away"]] == winners and final["neutral"] is True
    assert champion == winner(final)
expected_cash = a["build"]["bank"]["_state"]["cash"] + (18 if winner(managed)==0 else 12)
assert seen["cash"] == expected_cash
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
    z.writestr("README.txt",f"Generated isolated installed Linux Academy Base {stage}. Genuine postseason scores {scores}, manager regular wins {wins}, champion {champion}, close award {award}. Exact two native save revisions; not original player data.\n")
with zipfile.ZipFile(output) as z:
    assert z.testzip() is None and all(z.read(name)==raw for name,raw in zip(names,raws))
print(json.dumps(dict(stage=stage,scores=scores,wins=wins,champion=champion,award=award,cash=seen["cash"],
                      primary=seen["primary"],backup=seen["backup"],zip_path=str(output),
                      zip_size=output.stat().st_size,zip_sha=sha(output.read_bytes()))))
