extends RefCounted
## Roster ratings and direct authored identity resources, atomically. This
## never writes a project file, changes a game profile or publishes content.
## Unsupported workspace fields are refused as a unit, not silently dropped.
const Workspace=preload("res://studio/workspace_document.gd")
const Roster=preload("res://studio/roster_document.gd")
const TARGET="res://src/gameplay/season/season_player_catalog.gd"
const ROOT="user://studio_source_candidates"
const IDENTITY_FIELDS={"name":"display_name","bats":"bats","throws":"throws","switch_hitter":"switch_hitter"}
const SCHEMA="wiffaltro-studio-source-candidate-v2"
const SCHEMA_V3="wiffaltro-studio-source-candidate-v3"

static func compile(value: Variant)->Dictionary:
	var doc:=Workspace.validate(value)
	var changes:=Workspace.diff(doc)
	if doc.is_empty() or changes.is_empty():return {"ok":false,"error":"No valid changes to compile."}
	var ratings: Array[Dictionary]=[]
	var identities: Dictionary={}
	for change: Dictionary in changes:
		if change.domain!="Roster":
			return {"ok":false,"error":"Mixed or unsupported draft domains stay in Workspace; nothing was compiled."}
		if SeasonPlayerCatalog.STATS.has(change.field):ratings.append(change)
		elif IDENTITY_FIELDS.has(change.field):
			if not identities.has(change.id):identities[change.id]=[]
			identities[change.id].append(change)
		else:return {"ok":false,"error":"Unsupported roster field stays in Workspace; nothing was compiled."}
	var patches: Array[Dictionary]=[]
	if not ratings.is_empty():
		var result:=_rating_patch(doc)
		if not result.ok:return result
		patches.append(result.patch)
	var ids: Array=identities.keys();ids.sort()
	for id: String in ids:
		var result:=_identity_patch(id,identities[id])
		if not result.ok:return result
		patches.append(result.patch)
	patches.sort_custom(func(a: Dictionary,b: Dictionary)->bool:return a.target<b.target)
	var seen: Dictionary={}
	for patch: Dictionary in patches:
		if seen.has(patch.target):return {"ok":false,"error":"Overlapping reviewed source target."}
		seen[patch.target]=true
	# Preserve exact historical v2 bytes when the review has one target.
	var workspace_json:=Workspace.encode(doc)
	if patches.size()==1:
		var patch: Dictionary=patches[0]
		return {"ok":true,"candidate":{"schema":SCHEMA,"workspace_revision":workspace_json.sha256_text(),"workspace_json":workspace_json,
			"target":patch.target,"before_sha256":patch.before_sha256,"after_sha256":patch.after_sha256,
			"changes":changes,"proposed_source":patch.proposed_source,"publication":"review_only"}}
	return {"ok":true,"candidate":{"schema":SCHEMA_V3,"workspace_revision":workspace_json.sha256_text(),"workspace_json":workspace_json,
		"targets":patches,"changes":changes,"publication":"review_only"}}

static func _rating_patch(doc: Dictionary)->Dictionary:
	var before:=FileAccess.get_file_as_string(TARGET)
	if before.is_empty() or before.sha256_text()!=FileAccess.get_sha256(TARGET):
		return {"ok":false,"error":"Exact source bytes unavailable."}
	var lines:=before.split("\n",true)
	var ids: Array=doc.roster.changes.keys();ids.sort()
	for id: String in ids:
		var current:=SeasonPlayerCatalog.profile(id)
		var edited:=Roster.profile(doc.roster,id)
		if current.is_empty() or edited.is_empty():return {"ok":false,"error":"Authored roster no longer matches."}
		var original: Array=[]
		var proposed: Array=[]
		for stat: String in SeasonPlayerCatalog.STATS:
			original.append(current.stats[stat]);proposed.append(edited.stats[stat])
		var prefix: String='\t"%s": ['%id
		var old_row: String=prefix+str(original)+","
		var new_row: String=prefix+str(proposed)+","
		var matches:=0
		for index: int in range(lines.size()):
			if lines[index].begins_with(prefix):
				if not lines[index].begins_with(old_row):return {"ok":false,"error":"Source row shape or original rating mismatch."}
				lines[index]=new_row+lines[index].substr(old_row.length())
				matches+=1
		if matches!=1:return {"ok":false,"error":"Expected exactly one authoritative roster row."}
	var after: String="\n".join(lines)
	if after==before:return {"ok":false,"error":"Candidate has no source change."}
	return _make_patch(TARGET,before,after)

static func _make_patch(target: String,before: String,after: String)->Dictionary:
	return {"ok":true,"patch":{"target":target.trim_prefix("res://"),"before_sha256":before.sha256_text(),
		"after_sha256":after.sha256_text(),"proposed_source":after}}

static func _identity_patch(id: String,changes: Array)->Dictionary:
	var player: PlayerDefinition=ContentDB.get_player(StringName(id))
	if player==null:return {"ok":false,"error":"Authored player resource unavailable."}
	var target: String=player.resource_path
	if target.get_base_dir()!="res://src/content/players" or target.get_extension()!="tres":
		return {"ok":false,"error":"Player source is not an approved direct resource."}
	var before:=FileAccess.get_file_as_string(target)
	if before.is_empty() or FileAccess.get_sha256(target)!=before.sha256_text():
		return {"ok":false,"error":"Exact player source bytes unavailable."}
	var lines:=before.split("\n",true)
	var id_line: String="id = "+var_to_str(StringName(id))
	if lines.count(id_line)!=1:return {"ok":false,"error":"Expected one exact stable authored player ID."}
	for change: Dictionary in changes:
		var field: String=IDENTITY_FIELDS[change.field]
		var prefix: String=field+" = "
		var old_line: String=prefix+var_to_str(change.before)
		var new_line: String=prefix+var_to_str(change.after)
		var matches:=0
		for index: int in range(lines.size()):
			if lines[index].begins_with(prefix):
				if lines[index]!=old_line:return {"ok":false,"error":"Player resource property differs from reviewed value."}
				lines[index]=new_line;matches+=1
		if matches!=1:return {"ok":false,"error":"Expected one explicit authored identity property."}
	var after: String="\n".join(lines)
	if before==after:return {"ok":false,"error":"Candidate has no source change."}
	return _make_patch(target,before,after)

static func encode_review(candidate: Dictionary)->String:
	return JSON.stringify(candidate,"",true)+"\n"

static func verify_review(raw: String)->Dictionary:
	# Recompile the self-contained workspace with current real source. The
	# externally supplied code text, diff, path or hashes are never trusted.
	if raw.is_empty() or raw.to_utf8_buffer().size()>1048576:return {}
	var parsed: Variant=JSON.parse_string(raw)
	if not parsed is Dictionary or parsed.get("schema") not in [SCHEMA,SCHEMA_V3] or not parsed.get("workspace_json") is String:return {}
	var workspace_json: String=parsed.workspace_json
	if workspace_json.sha256_text()!=parsed.get("workspace_revision"):return {}
	var doc:=Workspace.decode(workspace_json)
	if doc.is_empty() or Workspace.encode(doc)!=workspace_json:return {}
	var regenerated:=compile(doc)
	if not regenerated.ok or encode_review(regenerated.candidate)!=raw:return {}
	return regenerated.candidate

static func save(value: Variant)->String:
	if not Roster.studio_storage_admitted():return ""
	var result:=compile(value)
	if not result.ok:return ""
	var encoded:=encode_review(result.candidate)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))!=OK:return ""
	var path:=ROOT+"/"+encoded.sha256_text()+".json"
	if FileAccess.file_exists(path):return path if FileAccess.get_file_as_string(path)==encoded else ""
	var pending:=path+".pending"
	if FileAccess.file_exists(pending):return ""
	var file:=FileAccess.open(pending,FileAccess.WRITE)
	if file==null:return ""
	file.store_string(encoded);file.flush()
	var err:=file.get_error();file.close()
	if err!=OK or FileAccess.get_file_as_string(pending)!=encoded or FileAccess.file_exists(path):return ""
	return path if DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(path))==OK else ""
