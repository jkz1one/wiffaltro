extends Node
## Controlled score-proof reducer checks only; no physical game, save, or actual earned title.
const CareerRules=preload("res://src/gameplay/season/club_league_career.gd")
const Unlocks=preload("res://src/gameplay/season/league_unlocks.gd")
const FINISHES=["missed","semifinal","runner_up","champion"]
const BASE_AWARD={"missed":35,"semifinal":65,"runner_up":95,"champion":180}
var failures:=0
var checks:=0

func _check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("LEAGUE_TERMINAL_FAIL ",label)

func _winner_row(id: int,away: int,home: int,winner: int) -> Array:
	return [id,away,home,1 if winner==away else 0,1 if winner==home else 0]

func _proof(league: String,tier: int,finish: String) -> Dictionary:
	var season:=SeasonState.new()
	var draws: Array=[0.15,0.25,0.35,0.45,0.55,0.65]
	for draw: float in draws: season.teams.append({"draw":draw})
	season._build_schedule()
	if league!="standard":
		season.league_rules=LeagueRules.capture_tier(league,tier,8107 if league=="scramble" else null)
		if season.league_rules.is_empty(): return {}
		SeasonDoubleheader.install_schedule(season)
	var scores: Array=[]
	for id: int in range(30):
		var match_row: Dictionary=season.schedule.filter(func(row: Dictionary) -> bool: return row.id==id)[0]
		var away: int=match_row.away
		var home: int=match_row.home
		var winner: int=home
		if 0 in [away,home]:
			winner=(home if away==0 else away) if finish=="missed" else 0
		var score:=_winner_row(id,away,home,winner)
		scores.append(score)
		season.results.append({"id":id,"away":away,"home":home,"away_runs":score[3],"home_runs":score[4]})
	var seeds: Array=season.standings().slice(0,4).map(func(row: Dictionary) -> int: return row.team)
	if (0 in seeds)!=(finish!="missed"): return {}
	var finalists: Array=[]
	for i: int in range(2):
		var away: int=seeds[3-i]
		var home: int=seeds[i]
		var winner: int=home
		if 0 in [away,home]: winner=(home if away==0 else away) if finish=="semifinal" else 0
		scores.append(_winner_row(30+i,away,home,winner))
		finalists.append(winner)
	finalists.sort_custom(func(a: int,b: int) -> bool: return seeds.find(a)<seeds.find(b))
	var away: int=finalists[1]
	var home: int=finalists[0]
	var winner: int=home
	if 0 in finalists: winner=0 if finish=="champion" else (home if away==0 else away)
	scores.append(_winner_row(32,away,home,winner))
	var proof: Dictionary={"draws":draws,"scores":scores}
	if league!="standard":
		proof.version=ClubSeasonRecord.LEAGUE_VERSION
		proof.league_rules=season.league_rules.duplicate(true)
	return proof

func _check_case(league: String,tier: int,finish: String) -> void:
	var label: String="%s:D%d:%s"%[league,tier,finish]
	var proof:=_proof(league,tier,finish)
	var record:=ClubSeasonRecord.analyze(proof)
	var wins: int=0 if finish=="missed" else 10
	if record.is_empty():
		_check(false,label+" proof");return
	_check(record.finish==finish and record.wins==wins and record.games==10,label+" terminal classification")
	var first:=ClubSeasonRecord.receipt(proof,true,tier)
	var again:=ClubSeasonRecord.receipt(proof,false,tier)
	var finish_award: int=floori(float(BASE_AWARD[finish]*(100+5*tier))/100.0)
	var record_award: int=15 if wins==10 else 0
	var bonus: int=25 if finish=="champion" else 0
	_check(first.get("version")==tier+1 and first.get("finish_award")==finish_award and first.get("record_bonus")==record_award and first.get("first_bonus")==bonus and first.get("total")==finish_award+record_award+bonus,label+" exact first award")
	_check(again.get("total")==finish_award+record_award and again.get("first_bonus")==0,label+" repeated award")
	var row: Dictionary={"seed":8107,"league":league,"tier":tier,"status":"completed","proof":proof,"receipt":first}
	if league!="standard": row.league_rules=proof.league_rules.duplicate(true)
	var prefix: Dictionary={}
	for earlier: int in range(tier): prefix[CareerRules.title_key(league,earlier)]=true
	var key: String=CareerRules.title_key(league,tier)
	var titles:=prefix.duplicate(true)
	var folded:=ClubCareer._progression_record(row,titles)
	var expected:=prefix.duplicate(true)
	if finish=="champion": expected[key]=true
	_check(folded.get("finish")==finish and titles==expected,label+" own-title fold only")
	_check((key in titles)==(finish=="champion"),label+" loss never promotes")
	if tier>0:
		var foreign: Dictionary={CareerRules.title_key("dugout" if league!="dugout" else "standard",tier-1):true}
		var foreign_before:=foreign.duplicate(true)
		_check(ClubCareer._progression_record(row,foreign).is_empty() and foreign==foreign_before,label+" foreign prior title refused")
	if finish=="champion":
		var duplicate:=titles.duplicate(true)
		_check(ClubCareer._progression_record(row,duplicate).is_empty() and duplicate==titles,label+" duplicate first bonus refused")
		var repeat_row:=row.duplicate(true);repeat_row.receipt=again
		_check(not ClubCareer._progression_record(repeat_row,duplicate).is_empty() and duplicate==titles,label+" legitimate repeat title ordinary reward")
	var tampered:=row.duplicate(true);tampered.receipt.total+=1
	var unchanged:=prefix.duplicate(true)
	_check(ClubCareer._progression_record(tampered,unchanged).is_empty() and unchanged==prefix,label+" altered award refused")
	var unpaid:=row.duplicate(true);unpaid.proof.scores=unpaid.proof.scores.slice(0,30)
	unchanged=prefix.duplicate(true)
	_check(ClubCareer._progression_record(unpaid,unchanged).is_empty() and unchanged==prefix,label+" unfinished proof refused")
	var bad_fixture:=proof.duplicate(true);bad_fixture.scores[32][1]=bad_fixture.scores[32][2]
	_check(ClubSeasonRecord.analyze(bad_fixture).is_empty(),label+" invalid final opponent refused")

func _ready() -> void:
	var leagues: Array[String]=["standard"]
	leagues.append_array(CareerRules.IDS)
	for league: String in leagues:
		for tier: int in range(5):
			for finish: String in FINISHES: _check_case(league,tier,finish)
	print("LEAGUE_TERMINAL_PROGRESSION checks=",checks," failures=",failures," controlled_cases=",leagues.size()*5*FINISHES.size()," physical_games=0 saves=0")
	get_tree().quit(0 if failures==0 else 1)
