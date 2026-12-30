extends RefCounted
## Portable Studio authoring proposal: all independently validated
## documents, deterministic diff and combined detached preview. Never a
## production content package, installed save, or publishing authority.
const Roster=preload("res://studio/roster_document.gd")
const Pitch=preload("res://studio/pitch_document.gd")
const Economy=preload("res://studio/economy_document.gd")
const Venue=preload("res://studio/venue_document.gd")
const League=preload("res://studio/league_document.gd")
const SCHEMA="wiffaltro-studio-workspace-v1"
const SCHEMA_V2="wiffaltro-studio-workspace-v2"
const ROOT="user://studio_workspace_drafts"
const MAX_BYTES=393216

static func create(roster: Variant,pitch: Variant,economy: Variant)->Dictionary:
	var r:=Roster.validate(roster)
	var p:=Pitch.validate(pitch)
	var e:=Economy.validate(economy)
	if r.is_empty() or p.is_empty() or e.is_empty():return {}
	return {"schema":SCHEMA,"roster":r,"pitch":p,"economy":e}

static func create_v2(roster: Variant,pitch: Variant,economy: Variant,venue: Variant,league: Variant)->Dictionary:
	var doc:=create(roster,pitch,economy)
	var v:=Venue.validate(venue)
	var l:=League.validate(league)
	if doc.is_empty() or v.is_empty() or l.is_empty():return {}
	doc.schema=SCHEMA_V2;doc.venue=v;doc.league=l
	return doc

static func baseline()->Dictionary:
	return create_v2(Roster.new_document(),Pitch.new_document(),Economy.new_document(),Venue.new_document(),League.new_document())

static func validate(value: Variant)->Dictionary:
	if not value is Dictionary:return {}
	if value.size()==4 and value.get("schema")==SCHEMA:
		return create(value.get("roster"),value.get("pitch"),value.get("economy"))
	if value.size()==6 and value.get("schema")==SCHEMA_V2:
		return create_v2(value.get("roster"),value.get("pitch"),value.get("economy"),value.get("venue"),value.get("league"))
	return {}

static func extend(value: Variant)->Dictionary:
	var doc:=validate(value)
	if doc.is_empty() or doc.schema==SCHEMA_V2:return doc
	return create_v2(doc.roster,doc.pitch,doc.economy,Venue.new_document(),League.new_document())

static func diff(value: Variant)->Array[Dictionary]:
	var doc:=validate(value)
	var result: Array[Dictionary]=[]
	if doc.is_empty():return result
	var players:=Roster.catalog()
	var pitches:=Pitch.catalog()
	var prices:=Economy.catalog()
	var ids: Array=doc.roster.changes.keys()
	for id: String in doc.roster.get("details",{}):
		if not ids.has(id):ids.append(id)
	ids.sort()
	for id: String in ids:
		var row: Dictionary=players[id]
		for field: String in doc.roster.changes.get(id,{}):
			var after: Variant=doc.roster.changes[id][field]
			if row.stats[field]!=after:
				result.append({"domain":"Roster","id":id,"name":row.name,"field":field,"before":row.stats[field],"after":after})
		for field: String in doc.roster.get("details",{}).get(id,{}):
			var before: Variant=row.get(field)
			var after: Variant=doc.roster.details[id][field]
			if before!=after:result.append({"domain":"Roster","id":id,"name":row.name,"field":field,"before":before,"after":after})
	ids=doc.pitch.changes.keys();ids.sort()
	for id: String in ids:
		var fields: Array=doc.pitch.changes[id].keys();fields.sort()
		for field: String in fields:
			result.append({"domain":"Pitch","id":id,"name":pitches[id].name,"field":field,
				"before":pitches[id].values[field],"after":doc.pitch.changes[id][field]})
	ids=doc.economy.changes.keys();ids.sort()
	for id: String in ids:
		result.append({"domain":"Economy","id":id,"name":prices[id].name,"field":"price",
			"before":prices[id].price,"after":doc.economy.changes[id]})
	if doc.schema==SCHEMA_V2:
		var yard:=Venue.new_document()
		for field: String in ["cleared","receiver","cone_site","chair_site","chair_yaw"]:
			if doc.venue[field]!=yard[field]:
				result.append({"domain":"Venue","id":"starter-yard","name":"Starter yard","field":field,"before":yard[field],"after":doc.venue[field]})
		ids=doc.league.changes.keys();ids.sort()
		for id: String in ids:
			for field: String in ["win_delta","loss_delta"]:
				var delta: int=doc.league.changes[id][field]
				if delta!=0:result.append({"domain":"Leagues","id":id,"name":id,"field":field,"before":0,"after":delta})
	return result

static func preview_player(value: Variant,player_id: String)->PlayerDefinition:
	var doc:=validate(value)
	if doc.is_empty():return null
	var player:=Roster.preview_player(doc.roster,player_id)
	if player==null:return null
	return _tune_player(doc.pitch,player)

static func _tune_player(pitch_doc: Dictionary,player: PlayerDefinition)->PlayerDefinition:
	# The roster adapter supplied actual mastered recipe resources. Only
	# explicitly changed pitch IDs are re-materialized from the draft.
	for index: int in range(player.starting_pitches.size()):
		var recipe: PitchDefinition=player.starting_pitches[index]
		if pitch_doc.changes.has(String(recipe.id)):
			var tuned:=Pitch.materialized_recipe(pitch_doc,String(recipe.id),recipe.mastery_level,int(player.pitching_style))
			if tuned==null:return null
			player.starting_pitches[index]=tuned
	return player

static func exhibition(value: Variant,player_id: String)->MatchState:
	var doc:=validate(value)
	if doc.is_empty():return null
	var trial:=_field_trial(doc,player_id)
	return trial.get("state")

static func field_trial(value: Variant,player_id: String)->Dictionary:
	var doc:=validate(value)
	return {} if doc.is_empty() else _field_trial(doc,player_id)

static func _field_trial(doc: Dictionary,player_id: String)->Dictionary:
	var trial: Dictionary={}
	if doc.schema==SCHEMA_V2 and doc.venue!=Venue.new_document():
		trial=Venue.field_trial(doc.venue,doc.roster,player_id)
	else:
		trial={"state":Roster.exhibition(doc.roster,player_id)}
	var state: MatchState=trial.get("state")
	if state==null:return {}
	# Every owner here is a disposable match definition. Roster.exhibition
	# already creates the proper detached player ratings; apply only
	# individually changed pitch recipes to those exact definitions.
	for team: TeamMatchState in [state.away_team,state.home_team]:
		for player: PlayerMatchState in team.roster:
			if _tune_player(doc.pitch,player.definition)==null:return {}
	return trial

static func price_trial(value: Variant,item_id: String,wins: int,losses: int)->Dictionary:
	var doc:=validate(value)
	return {} if doc.is_empty() else Economy.purchase_trial(doc.economy,item_id,wins,losses)

static func reward_trial(value: Variant,id: String,own: int,opponent: int)->Dictionary:
	var doc:=validate(value)
	return {} if doc.is_empty() or doc.schema!=SCHEMA_V2 else League.scenario(doc.league,id,own,opponent)

static func encode(value: Variant)->String:
	var doc:=validate(value)
	return "" if doc.is_empty() else JSON.stringify(doc,"",true)+"\n"

static func decode(encoded: String)->Dictionary:
	if encoded.is_empty() or encoded.to_utf8_buffer().size()>MAX_BYTES:return {}
	var parser:=JSON.new()
	if parser.parse(encoded)!=OK:return {}
	return validate(parser.data)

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
	return decode(encoded) if encoded.sha256_text()==id else {}

static func revisions()->Array[String]:
	var result: Array[String]=[]
	if not Roster.studio_storage_admitted():return result
	var dir:=DirAccess.open(ROOT)
	if dir==null:return result
	for file: String in dir.get_files():
		if file.get_extension()!="json":continue
		var id:=file.get_basename()
		if not open_revision(id).is_empty():result.append(id)
	result.sort()
	return result
