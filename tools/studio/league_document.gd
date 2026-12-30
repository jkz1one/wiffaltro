extends RefCounted
## Current authored league policy inspection and draft-only payout deltas.
## No title, access, career creation, reward or production rules written.
const Roster=preload("res://studio/roster_document.gd")
const Unlocks=preload("res://src/gameplay/season/league_unlocks.gd")
const TierEconomy=preload("res://src/gameplay/season/league_tier_economy.gd")
const SCHEMA="wiffaltro-studio-league-v1"
const ROOT="user://studio_league_drafts"
const SEED=41
const MAX_BYTES=65536
static var _rows: Dictionary={}
static var _base: String=""

static func key(league: String,tier: int)->String:return "%s:%d"%[league,tier]

static func catalog()->Dictionary:
	if not _rows.is_empty():return _rows.duplicate(true)
	var result: Dictionary={}
	for league: String in Unlocks.IDS:
		for tier: int in range(5):
			# Standard uses its original build-format economy, not the named
			# league tier descriptor. Its base income is the exact Standard rule.
			var seed: Variant=SEED if league=="scramble" else null
			var rules: Dictionary=LeagueRules.capture(league,0,seed) if league=="standard" else LeagueRules.capture_tier(league,tier,seed)
			if rules.is_empty() or LeagueRules.normalized(rules).is_empty():return {}
			var term: String=(SeasonSponsorCatalog.D3_RULE if tier==3 else (SeasonSponsorCatalog.D4_RULE if tier==4 else "")) if league=="standard" else TierEconomy.sponsor_rule(rules)
			var requirement: String=Unlocks.requirement(league)
			if tier>0:requirement+=" Win "+league.capitalize()+" "+("Base" if tier==1 else "D%d"%(tier-1))+"."
			result[key(league,tier)]={"league":league,"tier":tier,"rules":rules,"capacity":LeagueRules.capacities(rules),
				"requirement":requirement,"sponsor_term":term,"positive_reroll_surcharge":1 if tier>0 else 0,
				"sweep_bonus":SeasonDoubleheaderRules.SWEEP_BONUS if league=="doubleheader" else 0}
	_rows=result.duplicate(true);return result

static func base_id()->String:
	if not _base.is_empty():return _base
	var rows:=catalog()
	if rows.size()!=45:return ""
	# Bind to actual policy source and projected descriptors. Stale draft
	# data cannot be silently accepted after a rule implementation changes.
	var paths=["res://src/gameplay/season/league_rules.gd","res://src/gameplay/season/league_unlocks.gd","res://src/gameplay/season/league_tier_economy.gd","res://src/gameplay/season/season_doubleheader_rules.gd"]
	var pins: PackedStringArray=[]
	for path: String in paths:
		var hash:=FileAccess.get_sha256(path)
		if hash.is_empty():return ""
		pins.append(hash)
	_base=(SCHEMA+"\n"+"\n".join(pins)+"\n"+JSON.stringify(rows,"",true)).sha256_text()
	return _base

static func new_document()->Dictionary:
	var id:=base_id()
	return {} if id.is_empty() else {"schema":SCHEMA,"base_id":id,"changes":{}}

static func _minimum(rules: Dictionary,win: bool)->int:
	return LeagueRules.game_income(rules,win,1 if win else 0,0 if win else 9999)

static func validate(value: Variant)->Dictionary:
	var rows:=catalog()
	var base:=base_id()
	if base.is_empty() or not value is Dictionary or value.size()!=3 or value.get("schema")!=SCHEMA or value.get("base_id")!=base or not value.get("changes") is Dictionary:return {}
	var changes: Dictionary={}
	for id in value.changes:
		if not id is String or not rows.has(id) or not value.changes[id] is Dictionary:return {}
		var row: Dictionary=value.changes[id]
		if row.size()!=2 or not SeasonOwnership._whole(row.get("win_delta"),-_minimum(rows[id].rules,true),100) or not SeasonOwnership._whole(row.get("loss_delta"),-_minimum(rows[id].rules,false),100):return {}
		if int(row.win_delta)!=0 or int(row.loss_delta)!=0:changes[id]={"win_delta":int(row.win_delta),"loss_delta":int(row.loss_delta)}
	return {"schema":SCHEMA,"base_id":base,"changes":changes}

static func set_deltas(value: Variant,id: String,win_delta: Variant,loss_delta: Variant)->Dictionary:
	var doc:=validate(value)
	if doc.is_empty() or not catalog().has(id):return {}
	doc.changes[id]={"win_delta":win_delta,"loss_delta":loss_delta}
	return validate(doc)

static func scenario(value: Variant,id: String,own: int,opponent: int)->Dictionary:
	var doc:=validate(value)
	var rows:=catalog()
	if doc.is_empty() or not rows.has(id) or not LeagueRules.final_scores_valid(own,opponent,own>opponent):return {}
	var row: Dictionary=rows[id]
	var win: bool=own>opponent
	var actual:=LeagueRules.game_income(row.rules,win,own,opponent)
	if actual<0:return {}
	var delta: int=doc.changes.get(id,{}).get("win_delta" if win else "loss_delta",0)
	# Explicit draft proposal layered on the actual base reward (not
	# sponsor effects, playoffs, title or Doubleheader settlement).
	return {"current":actual,"proposed":actual+delta,"win":win,"delta":delta,"sweep_bonus":row.sweep_bonus,"capacity":row.capacity.duplicate(true)}

static func encode(value: Variant)->String:
	var doc:=validate(value)
	return "" if doc.is_empty() else JSON.stringify(doc,"",true)+"\n"

static func save_revision(value: Variant)->String:
	if not Roster.studio_storage_admitted():return ""
	var encoded:=encode(value)
	if encoded.is_empty() or encoded.to_utf8_buffer().size()>MAX_BYTES:return ""
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))!=OK:return ""
	var path:=ROOT+"/"+encoded.sha256_text()+".json"
	if FileAccess.file_exists(path):return path if FileAccess.get_file_as_string(path)==encoded else ""
	var pending:=path+".pending"
	if FileAccess.file_exists(pending):return ""
	var file:=FileAccess.open(pending,FileAccess.WRITE)
	if file==null:return ""
	file.store_string(encoded);file.flush()
	var error:=file.get_error();file.close()
	if error!=OK or FileAccess.get_file_as_string(pending)!=encoded or FileAccess.file_exists(path):return ""
	return path if DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(path))==OK else ""

static func open_revision(id: String)->Dictionary:
	if not Roster.studio_storage_admitted() or id.length()!=64 or not id.is_valid_hex_number(false) or id!=id.to_lower():return {}
	var file:=FileAccess.open(ROOT+"/"+id+".json",FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:return {}
	var encoded:=file.get_as_text();file.close()
	if encoded.sha256_text()!=id:return {}
	var parser:=JSON.new()
	if parser.parse(encoded)!=OK:return {}
	return validate(parser.data)

static func revisions()->Array[String]:
	var result: Array[String]=[]
	if not Roster.studio_storage_admitted():return result
	var dir:=DirAccess.open(ROOT)
	if dir==null:return result
	for file: String in dir.get_files():
		if file.get_extension()!="json":continue
		var id:=file.get_basename()
		if not open_revision(id).is_empty():result.append(id)
	result.sort();return result
