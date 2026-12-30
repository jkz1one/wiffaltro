extends RefCounted
## Wiffaltro Studio v1: detached authored base roster document.
## No career, wallet, save reader, runtime registry edits or publishing.
const SCHEMA := "wiffaltro-studio-roster-v1"
const ValueContract = preload("res://src/gameplay/season/club_value_contract.gd")
const MAX_BYTES := 262144
const DRAFT_ROOT := "user://studio_roster_drafts"
const STUDIO_NAME := "Wiffaltro Studio"
const STUDIO_USER_DIR := "WiffaltroStudio-v1"


static func studio_storage_admitted() -> bool:
	return ProjectSettings.get_setting("application/config/name") == STUDIO_NAME \
		and ProjectSettings.get_setting("application/config/use_custom_user_dir") == true \
		and ProjectSettings.get_setting("application/config/custom_user_dir_name") == STUDIO_USER_DIR


static func catalog() -> Dictionary:
	var rows: Dictionary = {}
	for id: String in SeasonPlayerCatalog.ids():
		var source: PlayerDefinition = ContentDB.get_player(StringName(id))
		var base: Dictionary = SeasonPlayerCatalog.profile(id)
		if source == null or not source.is_valid_definition() or source.natural_delivery == null or base.is_empty():
			return {}
		if not _valid_stats(base.get("stats")) or base.get("stats") != base.get("base"):
			return {}
		rows[id] = {
			"name": source.display_name, "bats": int(source.bats), "throws": int(source.throws),
			"switch_hitter": source.switch_hitter, "delivery": String(source.natural_delivery.id),
			"stats": base.stats.duplicate(true), "capacity": int(base.capacity),
			"active": base.active.duplicate(), "mastery": base.mastery.duplicate()
		}
	return rows


static func _valid_stats(value: Variant) -> bool:
	if not value is Dictionary or value.size() != SeasonPlayerCatalog.STATS.size():
		return false
	for name: String in SeasonPlayerCatalog.STATS:
		if not ValueContract.whole(value.get(name), 1, SeasonPlayerCatalog.STAT_CAP):
			return false
	return true


static func _base_id(rows: Dictionary) -> String:
	if rows.is_empty():
		return ""
	# Scope is the editable roster projection, not the entire gameplay identity.
	return (SCHEMA + "\n" + SeasonPlayerCatalog.signature() + "\n" + JSON.stringify(rows, "", true)).sha256_text()


static func new_document() -> Dictionary:
	var base_id := _base_id(catalog())
	return {} if base_id.is_empty() else {"schema": SCHEMA, "base_id": base_id, "changes": {}}


static func validate(value: Variant) -> Dictionary:
	# JSON numbers are deliberately normalized to exact bounded integers.
	var rows := catalog()
	if rows.is_empty() or not value is Dictionary or value.size() != 3:
		return {}
	if value.get("schema") != SCHEMA or value.get("base_id") != _base_id(rows) or not value.get("changes") is Dictionary:
		return {}
	var changes: Dictionary = {}
	for id in value.changes:
		if not id is String or not rows.has(id) or not _valid_stats(value.changes[id]):
			return {}
		var stats: Dictionary = {}
		for name: String in SeasonPlayerCatalog.STATS:
			stats[name] = int(value.changes[id][name])
		if stats != rows[id].stats:
			changes[id] = stats
	return {"schema": SCHEMA, "base_id": value.base_id, "changes": changes}


static func set_stats(document: Variant, id: String, stats: Variant) -> Dictionary:
	var candidate := validate(document)
	if candidate.is_empty() or not catalog().has(id) or not _valid_stats(stats):
		return {}
	candidate.changes[id] = stats.duplicate()
	return validate(candidate)


static func profile(document: Variant, id: String) -> Dictionary:
	var candidate := validate(document)
	var base: Dictionary = SeasonPlayerCatalog.profile(id)
	if candidate.is_empty() or base.is_empty():
		return {}
	if candidate.changes.has(id):
		base.stats = candidate.changes[id].duplicate()
		base.base = base.stats.duplicate()
	return base


static func preview_player(document: Variant, id: String) -> PlayerDefinition:
	var draft := profile(document, id)
	if draft.is_empty():
		return null
	# Reuse the real match adapter; this retains existing progression formulas and
	# pitch mastery. The preview is detached and never registered with ContentDB.
	return ProgressionMatchAdapter.from_profile(draft, WorkingPitchCatalog.VERSION)


static func encode(document: Variant) -> String:
	var valid := validate(document)
	return "" if valid.is_empty() else JSON.stringify(valid, "", true) + "\n"


static func decode(encoded: String) -> Dictionary:
	if encoded.to_utf8_buffer().size() > MAX_BYTES:
		return {}
	var parser := JSON.new()
	if parser.parse(encoded) != OK:
		return {}
	return validate(parser.data)


static func save_revision(document: Variant) -> String:
	if not studio_storage_admitted():
		return ""
	var encoded := encode(document)
	if encoded.is_empty():
		return ""
	var absolute := ProjectSettings.globalize_path(DRAFT_ROOT)
	if DirAccess.make_dir_recursive_absolute(absolute) != OK:
		return ""
	# Content-addressed immutable revisions make Save repeatable and reversible.
	var path := DRAFT_ROOT + "/" + encoded.sha256_text() + ".json"
	if FileAccess.file_exists(path):
		return path if FileAccess.get_file_as_string(path) == encoded else ""
	var temp := path + ".pending"
	if FileAccess.file_exists(temp):
		return ""  # Interrupted writes are never opened or overwritten.
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(encoded)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_string(temp) != encoded:
		return ""
	# One Studio process owns its isolated project directory. No Career paths
	# are accepted and no existing revision may be overwritten.
	if FileAccess.file_exists(path) or DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) != OK:
		return ""
	return path


static func open_revision(id: String) -> Dictionary:
	if not studio_storage_admitted() or id.length() != 64 or not id.is_valid_hex_number(false) or id != id.to_lower():
		return {}
	var path := DRAFT_ROOT + "/" + id + ".json"
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return {}
	var encoded := file.get_as_text()
	file.close()
	if encoded.sha256_text() != id:
		return {}
	return decode(encoded)


static func revisions() -> Array[String]:
	var result: Array[String] = []
	if not studio_storage_admitted():
		return result
	var dir := DirAccess.open(DRAFT_ROOT)
	if dir == null:
		return result
	for file: String in dir.get_files():
		if file.get_extension() != "json":
			continue
		# The browser lists only immutable, valid drafts for this authored base.
		var id := file.get_basename()
		if not open_revision(id).is_empty():
			result.append(id)
	result.sort()
	return result


static func exhibition(document: Variant, selected_id: String) -> MatchState:
	var candidate := validate(document)
	if candidate.is_empty() or not catalog().has(selected_id):
		return null
	var ids := SeasonPlayerCatalog.ids()
	ids.erase(selected_id)
	ids.push_front(selected_id)
	if ids.size() < 8:
		return null
	var own: Array[PlayerDefinition] = []
	var rival: Array[PlayerDefinition] = []
	for i in range(8):
		var player := preview_player(candidate, ids[i])
		if player == null:
			return null
		if i < 4:
			own.append(player)
		else:
			rival.append(player)
	return MatchState.create(TeamMatchState.create("Studio Rivals", rival),
		TeamMatchState.create("Studio Club", own))
