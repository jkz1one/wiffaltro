extends Node
const Roster = preload("res://studio/roster_document.gd")
var failures := 0

func need(value: bool, label: String) -> void:
	if not value:
		failures += 1
		printerr("STUDIO_ROSTER_FAIL ", label)

func _ready() -> void:
	call_deferred("exercise")

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] in ["--reopen","--reopen-details"]:
		var restored := Roster.open_revision(args[1])
		need(not restored.is_empty(), "cold Studio revision reopen")
		if not restored.is_empty():
			var preview := Roster.preview_player(restored, "player.bailey_quinn")
			need(preview != null and preview.contact == 9 and preview.control == 8, "cold preview bridge")
			if args[0] == "--reopen-details":
				need(preview != null and preview.display_name == "Studio Bailey"
					and preview.bats == PlayerDefinition.Handedness.LEFT
					and preview.starting_pitches[0].id == &"pitch.overhand_curveball",
					"cold edited identity and Forward repertoire")
		print("STUDIO_COLD_PROBE failures=", failures)
		get_tree().quit(0 if failures == 0 else 1)
		return
	need(Roster.studio_storage_admitted(), "separate Studio storage")
	var rows := Roster.catalog()
	var id := "player.bailey_quinn"
	need(rows.size() == 48 and rows.has(id), "actual progression roster")
	if not rows.has(id):
		get_tree().quit(1)
		return
	var original := SeasonPlayerCatalog.profile(id)
	var original_resource := ContentDB.get_player(StringName(id))
	var original_contact := original_resource.contact
	need(rows[id].stats.contact == original.stats.contact and original_contact != original.stats.contact,
		"effective authored ratings not legacy resource ratings")
	# The present Career starts still use exactly the real Forward fresh rows.
	var fresh := Roster.Fresh.all_profiles()
	need(fresh.size() == rows.size() and fresh[id] == original and Roster.pitch_options().size() == 34,
		"current Forward fresh profiles and 34 conventional recipes")
	var document := Roster.new_document()
	var changed: Dictionary = original.stats.duplicate()
	changed.contact = 9
	changed.pitching = 8
	var draft := Roster.set_stats(document, id, changed)
	need(not draft.is_empty() and document.changes.is_empty(), "detached editing")
	need(Roster.profile(draft, id).stats == changed and Roster.profile(draft, id).base == changed,
		"draft matches effective base and current ratings")
	var preview := Roster.preview_player(draft, id)
	need(preview != null and preview.contact == 9 and preview.control == 8 and preview.stamina == 8,
		"consumed by existing progression match adapter")
	if preview != null:
		for field: String in SeasonPlayerCatalog.STATS:
			need(Roster.matches_rating(preview,field,changed[field]), "actual materialized rating "+field)
		need(not Roster.matches_rating(preview,"pitching",7) and not Roster.matches_rating(preview,"velocity",5), "incorrect or retired rating refused")
		preview.stamina=7
		need(not Roster.matches_rating(preview,"pitching",8), "both pitching properties required")
		preview.stamina=8
		need(preview.progression_test and preview.starting_pitches.size() == original.active.size(), "real repertoire retained")
		preview.contact = 1
		need(Roster.preview_player(draft, id).contact == 9, "detached preview")
	need(SeasonPlayerCatalog.profile(id) == original and original_resource.contact == original_contact, "authored source unchanged")
	need(Roster.set_stats(draft, "player.unknown", changed).is_empty(), "unknown id")
	var bad := changed.duplicate()
	bad.contact = 0
	need(Roster.set_stats(draft, id, bad).is_empty(), "zero invalid for progression")
	bad.contact = 4.5
	need(Roster.set_stats(draft, id, bad).is_empty(), "fractional rejected")
	bad = changed.duplicate()
	bad.velocity = 9
	need(Roster.set_stats(draft, id, bad).is_empty(), "legacy value is not editable")
	var stale := draft.duplicate(true)
	stale.base_id = "wrong"
	need(Roster.validate(stale).is_empty(), "stale base refused")
	need(Roster.decode(Roster.encode(draft)) == draft, "JSON roundtrip")
	var path := Roster.save_revision(draft)
	need(not path.is_empty() and path == Roster.save_revision(draft), "immutable idempotent save")
	if not path.is_empty():
		var hash_id := path.get_file().get_basename()
		need(Roster.open_revision(hash_id) == draft, "revision reopen")
		print("STUDIO_REVISION ", hash_id)
	var original_name = ProjectSettings.get_setting("application/config/name")
	ProjectSettings.set_setting("application/config/name", "Wiffaltro")
	need(Roster.save_revision(draft).is_empty(), "ordinary project storage refused")
	need(Roster.open_revision(path.get_file().get_basename()).is_empty(), "ordinary project read refused")
	ProjectSettings.set_setting("application/config/name", original_name)
	need(Roster.open_revision("../not-a-hash").is_empty(), "path escape refused")
	# Test corruption on a distinct synthetic draft so the canonical saved
	# revision remains available for the separate cold process.
	var altered := changed.duplicate()
	altered.contact = 8
	var second := Roster.set_stats(document, id, altered)
	var second_path := Roster.save_revision(second)
	need(not second_path.is_empty(), "second immutable revision")
	if not second_path.is_empty():
		var corrupt := FileAccess.open(second_path, FileAccess.WRITE)
		corrupt.store_string("corrupt test bytes")
		corrupt.close()
		need(Roster.open_revision(second_path.get_file().get_basename()).is_empty(), "corrupt revision rejected")
		need(Roster.save_revision(second).is_empty() and FileAccess.get_file_as_string(second_path) == "corrupt test bytes",
			"no overwrite of damaged revision")
	var pending_candidate := Roster.set_stats(document, id, original.stats)
	var pending_path := Roster.DRAFT_ROOT + "/" + Roster.encode(pending_candidate).sha256_text() + ".json.pending"
	var pending := FileAccess.open(pending_path, FileAccess.WRITE)
	pending.store_string("interrupted test")
	pending.close()
	need(Roster.save_revision(pending_candidate).is_empty() and FileAccess.get_file_as_string(pending_path) == "interrupted test",
		"interrupted write preserved, never opened as committed")
	# Exact v1 remains readable and its old bytes still name the same revision.
	var legacy := {"schema":Roster.SCHEMA,"base_id":Roster._base_id(rows),"changes":{id:changed}}
	var legacy_wire := Roster.encode(legacy)
	need(legacy_wire.sha256_text() == "9eb38dd70daf4e1cc0047709fea231f5638014550916ecf2225a9ab3bdbac6b2",
		"v1 exact revision identity retained")
	need(Roster.decode(legacy_wire) == legacy and Roster.save_revision(legacy).get_file().get_basename() == legacy_wire.sha256_text(),
		"v1 old revision still opens and saves")
	var details := Roster.details_for(legacy,id)
	details.name = "Studio Bailey"
	details.bats = 1
	details.switch_hitter = true
	var former: String = details.active[0]
	details.active[0] = "pitch.overhand_curveball"
	details.mastery.erase(former)
	details.mastery["pitch.overhand_curveball"] = 2
	var edited := Roster.set_details(legacy,id,details)
	need(not edited.is_empty() and edited.schema == Roster.SCHEMA_V2 and edited.changes == legacy.changes
		and legacy.schema == Roster.SCHEMA and not legacy.has("details"), "explicit v1 upgrade retains rating edit")
	var edited_player := Roster.preview_player(edited,id)
	var expected_player := Roster.V7Adapter.from_profile(Roster.profile(edited,id),Roster.Provider.VERSION)
	need(edited_player != null and expected_player != null and edited_player.display_name == details.name
		and edited_player.bats == PlayerDefinition.Handedness.LEFT and edited_player.switch_hitter
		and edited_player.starting_pitches[0].id == &"pitch.overhand_curveball"
		and edited_player.starting_pitches[0].nominal_velocity_mps == expected_player.starting_pitches[0].nominal_velocity_mps,
		"identity and exact Forward V7 pitch/style materializer")
	need(original_resource.display_name == rows[id].name and int(original_resource.bats) == rows[id].bats
		and SeasonPlayerCatalog.profile(id) == original, "authored identity and repertoire unchanged")
	var wrong := details.duplicate(true)
	wrong.name = "bad\nname"
	need(Roster.set_details(edited,id,wrong).is_empty(),"control chars refused")
	wrong = details.duplicate(true)
	wrong.active.append(wrong.active[0])
	need(Roster.set_details(edited,id,wrong).is_empty(),"duplicate pitch refused")
	wrong = details.duplicate(true)
	wrong.active[0]="pitch.super_curve"
	wrong.mastery.erase("pitch.overhand_curveball")
	wrong.mastery["pitch.super_curve"]=2
	need(Roster.set_details(edited,id,wrong).is_empty(),"reserved exotic cannot start in authored draft")
	wrong = details.duplicate(true)
	wrong.capacity=1
	need(Roster.set_details(edited,id,wrong).is_empty(),"capacity below repertoire refused")
	wrong = details.duplicate(true)
	wrong.mastery["pitch.overhand_curveball"]=6
	need(Roster.set_details(edited,id,wrong).is_empty(),"invalid mastery refused")
	need(Roster.decode(Roster.encode(edited))==edited,"v2 exact detached JSON roundtrip")
	var edited_path := Roster.save_revision(edited)
	need(not edited_path.is_empty() and Roster.open_revision(edited_path.get_file().get_basename()) == edited,
		"v2 immutable revision")
	if not edited_path.is_empty():
		print("STUDIO_DETAILS_REVISION ",edited_path.get_file().get_basename())
	var reverted := Roster.revert_player(edited,id)
	need(not reverted.is_empty() and reverted.changes.is_empty() and reverted.details.is_empty(),"full player revert")
	var reset := Roster.set_stats(draft, id, original.stats)
	need(not reset.is_empty() and reset.changes.is_empty(), "undo to authored values")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"), "no career save")
	print("STUDIO_ROSTER_PROBE failures=", failures, " profiles=", rows.size(), " scope=isolated_draft_and_adapter")
	get_tree().quit(0 if failures == 0 else 1)
