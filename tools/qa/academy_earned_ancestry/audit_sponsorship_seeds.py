"""Independently rederive final playoff seeds from an exact installed checkpoint."""
import hashlib
import json
import sys
import zipfile
from pathlib import Path

path=Path(sys.argv[1])
assert hashlib.sha256(path.read_bytes()).hexdigest()==sys.argv[2]
with zipfile.ZipFile(path) as p:
    assert p.testzip() is None
    raw=p.read("wiffaltro-installed-career-v1.json")
assert hashlib.sha256(raw).hexdigest()==sys.argv[3]
head, digest, body=raw.split(b"\n",2)
assert head==b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and hashlib.sha256(body).hexdigest().encode()==digest
save=json.loads(body)
assert save["active"]=="ordinary" and save["ordinary_state"]["ordinal"]==2
state=save["ordinary"]["state"]
assert state["league_rules"]["league"]=="sponsorship" and state["league_rules"]["tier"]==0
assert state["round_index"]==10
teams=state["teams"]
assert len(teams)==6 and teams[0]["name"]=="Yard Club"
standings=[dict(team=i,w=0,l=0,for_runs=0,against_runs=0,draw=team["draw"]) for i,team in enumerate(teams)]
played={}
schedule={int(x["id"]):x for x in state["schedule"]}
assert len(schedule)==30 and set(schedule)==set(range(30))
for row in state["results"]:
    i=int(row["id"])
    if i>=30:
        continue
    assert i not in played
    played[i]=True
    away,home,ar,hr=map(int,[row["away"],row["home"],row["away_runs"],row["home_runs"]])
    assert away!=home and ar!=hr and [away,home]==[schedule[i]["away"],schedule[i]["home"]]
    for a,b,rf,ra in ((away,home,ar,hr),(home,away,hr,ar)):
        s=standings[a]
        s["w"]+=int(rf>ra)
        s["l"]+=int(rf<ra)
        s["for_runs"]+=rf
        s["against_runs"]+=ra
assert len(played)==30 and all(x["w"]+x["l"]==10 for x in standings)
rank=lambda s:(s["w"],s["for_runs"]-s["against_runs"],s["for_runs"],s["draw"])
# Any exact tie on all four authored keys would need separate source-level review.
assert len({rank(x) for x in standings})==6
standings.sort(key=rank,reverse=True)
seeds=[s["team"] for s in standings[:4]]
assert seeds==state["playoff_seeds"]
assert len(state["semifinals"])==2
for i,row in enumerate(state["semifinals"]):
    assert row["id"]==30+i and [row["home"],row["away"]]==[seeds[i],seeds[3-i]]
print(json.dumps(dict(seeds=seeds,yard_seed=(seeds.index(0)+1 if 0 in seeds else None),yard=next(x for x in standings if x["team"]==0),
                      standings=standings,semifinals=state["semifinals"])))
