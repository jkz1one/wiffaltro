extends RefCounted
## Detached authored base roster documents. v1 rating drafts stay readable.
## No career, wallet, save reader, runtime registry edits or publishing.
const SCHEMA := "wiffaltro-studio-roster-v1"
const SCHEMA_V2 := "wiffaltro-studio-roster-v2"
const Provider = preload("res://src/gameplay/pitching/working_pitch_catalog_v7.gd")
const V7Adapter = preload("res://src/gameplay/season/successor_league_general_v2/match_adapter.gd")
const Fresh = preload("res://src/gameplay/season/successor_league_general_v2/fresh_profiles.gd")
const ValueContract = preload("res://src/gameplay/season/club_value_contract.gd")
const MAX_BYTES := 262144
const DRAFT_ROOT := "user://studio_roster_drafts"
const STUDIO_NAME := "Wiffaltro Studio"
const STUDIO_USER_DIR := "WiffaltroStudio-v1"
# Studio does not hot-reload authored source. Cache the immutable runtime
# provider inventory for this process; a new Studio launch rechecks it.
static var _pitch_signature := ""
static var _pitch_catalog: Dictionary = {}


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


static func _v2_base_id(rows: Dictionary) -> String:
	var roster_id := _base_id(rows)
	if _pitch_signature.is_empty():
		_pitch_signature = Provider.signature()
	var pitch_id: String = _pitch_signature
	if roster_id.is_empty() or pitch_id.is_empty():
		return ""
	return (SCHEMA_V2 + "\n" + roster_id + "\n" + pitch_id).sha256_text()


static func new_document() -> Dictionary:
	var base_id := _v2_base_id(catalog())
	return {} if base_id.is_empty() else {
		"schema": SCHEMA_V2, "base_id": base_id, "changes": {}, "details": {}
	}


static func _base_details(row: Dictionary) -> Dictionary:
	return {"name": row.name, "bats": row.bats, "throws": row.throws,
		"switch_hitter": row.switch_hitter, "capacity": row.capacity,
		"active": row.active.duplicate(), "mastery": row.mastery.duplicate()}


static func _valid_name(value: Variant) -> bool:
	if not value is String or value.length() < 1 or value.length() > 40 or value != value.strip_edges():
		return false
	for i in range(value.length()):
		var point: int = value.unicode_at(i)
		if point < 32 or (point >= 127 and point <= 159) or point in [8232, 8233]:
			return false
	return true


static func pitch_options() -> Dictionary:
	if not _pitch_catalog.is_empty():
		return _pitch_catalog.duplicate()
	var result: Dictionary = {}
	for recipe: PitchDefinition in Provider.conventional_recipes():
		if recipe == null:
			return {}
		var id := String(recipe.id)
		if id.is_empty() or result.has(id):
			return {}
		result[id] = recipe.display_name
	if result.is_empty():
		return {}
	_pitch_catalog = result.duplicate()
	_pitch_catalog.make_read_only()
	return result


static func _normalize_details(value: Variant, options: Dictionary) -> Dictionary:
	if not value is Dictionary or value.size() != 7 or not _valid_name(value.get("name")) \
			or not ValueContract.whole(value.get("bats"), 0, 1) or not ValueContract.whole(value.get("throws"), 0, 1) \
			or not value.get("switch_hitter") is bool or not ValueContract.whole(value.get("capacity"), 1, 8) \
			or not value.get("active") is Array or not value.get("mastery") is Dictionary \
			or value.active.is_empty() or value.active.size() > int(value.capacity) or value.mastery.size() != value.active.size():
		return {}
	var active: Array[String] = []
	var mastery: Dictionary = {}
	for id in value.active:
		# Authored starting profiles cannot start with a reserved exotic, retired
		# ID, display-name alias or duplicate. Practice lab is a separate lane.
		if not id is String or not options.has(id) or active.has(id) \
				or not ValueContract.whole(value.mastery.get(id), 1, SeasonDevelopment.PITCH_CAP):
			return {}
		active.append(id)
		mastery[id] = int(value.mastery[id])
	return {"name": value.name, "bats": int(value.bats), "throws": int(value.throws),
		"switch_hitter": value.switch_hitter, "capacity": int(value.capacity),
		"active": active, "mastery": mastery}


static func validate(value: Variant) -> Dictionary:
	# JSON numbers are deliberately normalized to exact bounded integers.
	var rows := catalog()
	if rows.is_empty() or not value is Dictionary:
		return {}
	var v2: bool = value.get("schema") == SCHEMA_V2
	var expected := _v2_base_id(rows) if v2 else _base_id(rows)
	if expected.is_empty() or (not v2 and value.get("schema") != SCHEMA) \
			or value.size() != (4 if v2 else 3) or value.get("base_id") != expected \
			or not value.get("changes") is Dictionary or (v2 and not value.get("details") is Dictionary):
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
	var result := {"schema": value.schema, "base_id": expected, "changes": changes}
	if v2:
		var options := pitch_options()
		if options.is_empty():
			return {}
		var details: Dictionary = {}
		for id in value.details:
			if not id is String or not rows.has(id):
				return {}
			var row := _normalize_details(value.details[id], options)
			if row.is_empty():
				return {}
			if row != _base_details(rows[id]):
				details[id] = row
		result["details"] = details
	return result


static func upgrade_document(document: Variant) -> Dictionary:
	var current := validate(document)
	if current.is_empty() or current.schema == SCHEMA_V2:
		return current
	var upgraded := new_document()
	if upgraded.is_empty():
		return {}
	upgraded.changes = current.changes.duplicate(true)
	return validate(upgraded)


static func details_for(document: Variant, id: String) -> Dictionary:
	var current := validate(document)
	var rows := catalog()
	if current.is_empty() or not rows.has(id):
		return {}
	return current.get("details", {}).get(id, _base_details(rows[id])).duplicate(true)


static func set_details(document: Variant, id: String, value: Variant) -> Dictionary:
	var candidate := upgrade_document(document)
	if candidate.is_empty() or not catalog().has(id):
		return {}
	var row := _normalize_details(value, pitch_options())
	if row.is_empty():
		return {}
	candidate.details[id] = row
	return validate(candidate)


static func revert_player(document: Variant, id: String) -> Dictionary:
	var candidate := validate(document)
	if candidate.is_empty() or not catalog().has(id):
		return {}
	candidate.changes.erase(id)
	if candidate.has("details"):
		candidate.details.erase(id)
	return validate(candidate)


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
	if candidate.get("details", {}).has(id):
		var edited: Dictionary = candidate.details[id]
		base.capacity = edited.capacity
		base.active = edited.active.duplicate()
		base.mastery = edited.mastery.duplicate()
	return base


static func preview_player(document: Variant, id: String) -> PlayerDefinition:
	var draft := profile(document, id)
	if draft.is_empty():
		return null
	# Use the exact current Forward V7 adapter, including detached recipe/style
	# materialization. Never assign data to the authored ContentDB resource.
	var result: PlayerDefinition = V7Adapter.from_profile(draft, Provider.VERSION)
	var current := details_for(document, id)
	if result == null or current.is_empty():
		return null
	result.display_name = current.name
	result.bats = current.bats as PlayerDefinition.Handedness
	result.throws = current.throws as PlayerDefinition.Handedness
	result.switch_hitter = current.switch_hitter
	return result


# Four player-facing Career ratings map onto the existing match definition.
# Pitching is one authored rating, realized through both command and stamina.
# Do not ask PlayerDefinition for a nonexistent "pitching" property.
static func matches_rating(player: PlayerDefinition, field: String, expected: Variant) -> bool:
	if player == null or not player.progression_test or not SeasonPlayerCatalog.STATS.has(field) \
			or not ValueContract.whole(expected, 1, SeasonPlayerCatalog.STAT_CAP):
		return false
	var rating: int = int(expected)
	if field == "pitching":
		return player.control == rating and player.stamina == rating
	return player.get(field) == rating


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
