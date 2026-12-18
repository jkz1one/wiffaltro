import hashlib, json, re, stat, sys, zipfile
from pathlib import Path
q, profile = map(Path, sys.argv[1:3]); profile=profile.resolve()
assert profile.name.startswith("wiffaltro-academy-ancestry-qual.")
leaf=profile/"WiffaltroCareerForwardQualification-v1"
slot="wiffaltro-installed-career-v1.json"
native=(q/"sponsor-ancestry-birth.log").read_text()
marker="SPONSOR_ANCESTRY_FRONTIER_PASS "
marks=[json.loads(x[len(marker):]) for x in native.splitlines() if x.startswith(marker)]
assert len(marks)==1 and not re.search(r"SCRIPT ERROR|^ERROR:|SPONSOR_ANCESTRY_FAIL",native,re.M)
mark=marks[0]
assert mark["mode"]=="birth" and mark["cash"]==0 and mark["credits"]==215 and mark["titles"]=={"0":True} and len(mark["picks"])==4
def sha(v): return hashlib.sha256(v).hexdigest()
with zipfile.ZipFile(q/"wiffaltro-academy-ancestry-standard-close-synthetic.zip") as z:
    source=z.read(slot)
    assert sha(source)=="566647973dd3167384699b76d3c31941c14541fb6f9683d05ca578096f41c9b8"
    original=source.split(b"\n",2)[2]
    exact=json.loads(original)
    assert len(exact["ordinary"]["state"]["results"])==33 and exact["ordinary_state"]["last_close"]["receipt"]["finish"]=="champion"
entries={}
for n,k,expected in [(slot,"primary",4),(slot+".bak","backup",3)]:
    f=leaf/n; mode=f.lstat().st_mode
    assert stat.S_ISREG(mode) and not mode&0o077
    raw=f.read_bytes(); assert sha(raw)==mark[k]
    header,digest,payload=raw.split(b"\n",2)
    assert header==b"WIFFALTRO-INSTALLED-CAREER-FORWARD-V1" and digest.decode()==sha(payload)
    d=json.loads(payload); state=d["ordinary"]["state"]; arc=d["ordinary_state"]["archive"]
    assert d["ordinary_state"]["ordinal"]==2 and arc["kind"]=="common-ordinary-predecessor-v1"
    assert arc["sha256"]==sha(arc["source"].encode())
    archived=json.loads(arc["source"])
    before=archived["ordinary_state"]
    proposal=before["proposal"]
    assert proposal["kind"]=="common-standard-to-sponsorship-proposal-v1" and proposal["league"]=="sponsorship" and proposal["tier"]==0
    assert proposal["close_id"]==exact["ordinary_state"]["last_close"]["id"]
    before["proposal"]=exact["ordinary_state"]["proposal"]
    assert archived==exact and d["common"]==exact["common"]
    assert state["league_rules"]["league"]=="sponsorship" and state["league_rules"]["tier"]==0
    assert len(state["picks"])==expected and not state["results"] and d["ordinary"]["build"]["bank"]["_state"]["cash"]==0
    for pat in (rb"BEGIN [A-Z ]*PRIVATE KEY",rb"AKIA[A-Z0-9]{16}",rb"(?:/home/|/tmp/|/Users/)",rb"[A-Za-z0-9._+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"):
        assert not re.search(pat,raw)
    entries[n]=raw
z=q/"wiffaltro-sponsor-ancestry-birth-synthetic.zip"
with zipfile.ZipFile(z,"x",zipfile.ZIP_DEFLATED,compresslevel=9) as pack:
    for n,raw in entries.items(): pack.writestr(n,raw)
    pack.writestr("SHA256SUMS","".join(sha(raw)+"  "+n+"\n" for n,raw in entries.items()))
    pack.writestr("README.txt","Isolated actual installed Career QA. Earned Standard Base title preserved, Sponsorship Base draft four authored picks, 215 Club Credits carried and zero Season Cash. Complete Standard championship and accepted Sponsorship proposal embedded in both slot revisions. No original player saves or authentication files.\n")
with zipfile.ZipFile(z) as pack:
    assert pack.testzip() is None and all(pack.read(n)==raw for n,raw in entries.items())
print(json.dumps({"primary":mark["primary"],"backup":mark["backup"],"picks":mark["picks"],"zip_size":z.stat().st_size,"zip_sha":sha(z.read_bytes()),"zip_path":str(z)}))
