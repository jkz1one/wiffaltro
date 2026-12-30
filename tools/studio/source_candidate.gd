extends RefCounted
## First compile boundary: a stats-only reviewed source proposal. This
## never writes a project file, changes a game profile or publishes content.
## Unsupported workspace fields are refused as a unit, not silently dropped.
const Workspace=preload("res://studio/workspace_document.gd")
const Roster=preload("res://studio/roster_document.gd")
const TARGET="res://src/gameplay/season/season_player_catalog.gd"
const ROOT="user://studio_source_candidates"
const SCHEMA="wiffaltro-studio-source-candidate-v2"

static func compile(value: Variant)->Dictionary:
	var doc:=Workspace.validate(value)
	var changes:=Workspace.diff(doc)
	if doc.is_empty() or changes.is_empty():return {"ok":false,"error":"No valid changes to compile."}
	for change: Dictionary in changes:
		if change.domain!="Roster" or not SeasonPlayerCatalog.STATS.has(change.field):
			return {"ok":false,"error":"This first compiler only supports roster base ratings. Other draft changes remain in Workspace; nothing was compiled."}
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
	var workspace_json:=Workspace.encode(doc)
	return {"ok":true,"candidate":{"schema":SCHEMA,"workspace_revision":workspace_json.sha256_text(),"workspace_json":workspace_json,
		"target":TARGET.trim_prefix("res://"),"before_sha256":before.sha256_text(),"after_sha256":after.sha256_text(),
		"changes":changes,"proposed_source":after,"publication":"review_only"}}

static func encode_review(candidate: Dictionary)->String:
	return JSON.stringify(candidate,"",true)+"\n"

static func verify_review(raw: String)->Dictionary:
	# Recompile the self-contained workspace with current real source. The
	# externally supplied code text, diff, path or hashes are never trusted.
	if raw.is_empty() or raw.to_utf8_buffer().size()>1048576:return {}
	var parsed: Variant=JSON.parse_string(raw)
	if not parsed is Dictionary or parsed.get("schema")!=SCHEMA or not parsed.get("workspace_json") is String:return {}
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
