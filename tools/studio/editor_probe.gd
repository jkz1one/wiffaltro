extends Node
const Roster = preload("res://studio/roster_document.gd")
const Editor = preload("res://studio/roster_editor.tscn")
var failures := 0


func need(value: bool, label: String) -> void:
	if not value:
		failures += 1
		printerr("STUDIO_EDITOR_FAIL ", label)


func _ready() -> void:
	call_deferred("exercise")


func exercise() -> void:
	var editor = Editor.instantiate()
	add_child(editor)
	await get_tree().process_frame
	need(editor._players.item_count == 48, "roster rendered into actual controls")
	var minimum: Vector2 = editor._shell.get_combined_minimum_size()
	need(minimum.x <= 700 and minimum.y <= 400, "compact minimum geometry")
	editor._search.text = "Bailey"
	editor._search.text_changed.emit("Bailey")
	need(editor.selected_id == "player.bailey_quinn" and editor._players.item_count == 1, "search selection")
	editor._ratings.contact.value = 9
	editor._ratings.pitching.value = 8
	var edited := Roster.profile(editor.document, editor.selected_id)
	need(edited.stats.contact == 9 and edited.stats.pitching == 8, "actual SpinBox event changes authored draft")
	editor._undo.pressed.emit()
	need(Roster.profile(editor.document, editor.selected_id).stats.pitching != 8, "undo via control")
	editor._ratings.pitching.value = 8
	editor._save()
	need(editor._revisions.item_count == 2, "saved revision browser")
	editor._revert()
	need(Roster.profile(editor.document, editor.selected_id) == SeasonPlayerCatalog.profile(editor.selected_id), "revert")
	editor._revisions.select(1)
	editor._open_saved()
	need(Roster.profile(editor.document, editor.selected_id).stats == edited.stats, "open exact draft")
	var before: String = Roster.encode(editor.document)
	editor._play.pressed.emit()
	await get_tree().process_frame
	await get_tree().physics_frame
	var lab: PitchBatLab = editor._lab
	need(is_instance_valid(lab) and not editor._shell.visible, "real field preview mounted")
	if is_instance_valid(lab):
		var player := lab._match_state.home_team.current_pitcher().definition
		need(player.id == &"player.bailey_quinn" and player.contact == 9 and player.control == 8,
			"real preview pitcher uses edited ratings")
		need(lab._player_is_pitching() and lab._pitch_actor != null, "real pitch actor ready")
		# Use the normal lab action handler for intro dismissal and pitch release.
		var advance := InputEventAction.new()
		advance.action = &"match_advance"
		advance.pressed = true
		if lab._match_presentation_director.blocks_gameplay():
			lab._unhandled_input(advance)
		await get_tree().process_frame
		var press := InputEventAction.new()
		press.action = &"pitch_release"
		press.pressed = true
		lab._unhandled_input(press)
		need(lab._release_controller.active, "actual input begins pitch release")
		await get_tree().create_timer(0.18).timeout
		var release := InputEventAction.new()
		release.action = &"pitch_release"
		release.pressed = false
		lab._unhandled_input(release)
		need(lab._throw_number > 0 and lab._pitch_actor.running, "actual edited-player pitch launches")
		editor._close_preview()
		await get_tree().process_frame
		need(editor._lab == null and editor._shell.visible, "return to editor")
	need(Roster.encode(editor.document) == before, "draft retained through preview")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"), "no installed Career save")
	print("STUDIO_EDITOR_PROBE failures=", failures, " scope=actual_controls_field_pitch_launch visual_render=false")
	get_tree().quit(0 if failures == 0 else 1)
