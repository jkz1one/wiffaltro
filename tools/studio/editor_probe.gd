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
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0] in ["--save-close", "--discard-close"]:
		await _quit_probe(args[0])
		return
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
	need(editor._dirty() and "UNSAVED CHANGES" in editor._draft_status.text, "persistent dirty indication")
	var unsaved := Roster.encode(editor.document)
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	need(editor._close_dialog.visible and get_tree().auto_accept_quit == false, "window close prompts instead of losing draft")
	editor._close_dialog.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	need(not editor._close_dialog.visible and Roster.encode(editor.document) == unsaved and editor._dirty(),
		"cancel close keeps unsaved draft")
	editor._undo.pressed.emit()
	need(Roster.profile(editor.document, editor.selected_id).stats.pitching != 8, "undo via control")
	editor._ratings.pitching.value = 8
	editor._display_name.text = "Studio Bailey"
	editor._display_name.text_submitted.emit("Studio Bailey")
	editor._bat_hand.select(1)
	editor._bat_hand.item_selected.emit(1)
	editor._switch.button_pressed = true
	var before_details := Roster.details_for(editor.document,editor.selected_id)
	need(before_details.name == "Studio Bailey" and before_details.bats == 1 and before_details.switch_hitter,
		"actual identity edit controls")
	# Remove one conventional pitch and choose an actual V7 curveball.
	editor._active_pitches.select(0)
	editor._active_pitches.item_selected.emit(0)
	var old_pitch: String = before_details.active[0]
	editor._remove_pitch.pressed.emit()
	var chosen := -1
	for index in range(editor._available_pitches.item_count):
		if editor._available_pitches.get_item_metadata(index) == "pitch.overhand_curveball":
			chosen = index
	need(chosen >= 0, "current Forward curveball option")
	if chosen < 0:
		get_tree().quit(1)
		return
	editor._available_pitches.select(chosen)
	editor._add_pitch.pressed.emit()
	editor._mastery.value = 2
	for _index in range(8):
		if editor._move_up.disabled:
			break
		editor._move_up.pressed.emit()
	var details := Roster.details_for(editor.document,editor.selected_id)
	need(details.active[0]=="pitch.overhand_curveball" and not details.active.has(old_pitch)
		and details.mastery["pitch.overhand_curveball"]==2, "actual pitch order and mastery controls")
	editor._save()
	need(editor._revisions.item_count == 2 and "Studio Bailey" in editor._revisions.get_item_text(1),
		"human-readable saved revision browser")
	need(not editor._dirty() and "NO UNSAVED CHANGES" in editor._draft_status.text, "save clears dirty state")
	editor._revert()
	need(Roster.profile(editor.document, editor.selected_id) == SeasonPlayerCatalog.profile(editor.selected_id)
		and Roster.details_for(editor.document,editor.selected_id).name=="Bailey Quinn","revert entire player")
	editor._revisions.select(1)
	editor._open_saved()
	need(Roster.profile(editor.document, editor.selected_id).stats == edited.stats
		and Roster.details_for(editor.document,editor.selected_id)==details,"open exact identity and ratings draft")
	var before: String = Roster.encode(editor.document)
	editor._play.pressed.emit()
	await get_tree().process_frame
	await get_tree().physics_frame
	var lab: PitchBatLab = editor._lab
	need(is_instance_valid(lab) and not editor._shell.visible, "real field preview mounted")
	if is_instance_valid(lab):
		var player := lab._match_state.home_team.current_pitcher().definition
		need(player.id == &"player.bailey_quinn" and player.contact == 9 and player.control == 8
			and player.display_name=="Studio Bailey" and player.bats==PlayerDefinition.Handedness.LEFT
			and player.starting_pitches[0].id==&"pitch.overhand_curveball",
			"real preview pitcher uses edited identity and Forward first pitch")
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
	editor._ratings.contact.value = 7
	var blocked := Roster.encode(editor.document)
	var temp := Roster.DRAFT_ROOT + "/" + blocked.sha256_text() + ".json.pending"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	file.store_string("test interrupted revision")
	file.close()
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	need(editor._close_dialog.visible, "dirty close visible before failed write")
	editor._close_dialog.get_ok_button().pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	need(editor._close_dialog.visible and editor._dirty() and Roster.encode(editor.document) == blocked
		and FileAccess.get_file_as_string(temp) == "test interrupted revision", "failed save-close refuses quitting or overwrite")
	editor._close_dialog.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"), "no installed Career save")
	print("STUDIO_EDITOR_PROBE failures=", failures, " scope=actual_controls_field_pitch_launch visual_render=false")
	get_tree().quit(0 if failures == 0 else 1)


func _quit_probe(mode: String) -> void:
	var editor = Editor.instantiate()
	add_child(editor)
	await get_tree().process_frame
	editor._search.text = "Bailey"
	editor._search.text_changed.emit("Bailey")
	editor._ratings.contact.value = 9
	var expected := Roster.encode(editor.document).sha256_text()
	need(editor._dirty(), "quit probe dirty")
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	need(editor._close_dialog.visible, "quit probe visible")
	if failures:
		get_tree().quit(1)
		return
	print("STUDIO_QUIT_PROBE ",mode," revision=",expected)
	if mode == "--save-close":
		editor._close_dialog.get_ok_button().pressed.emit()
	else:
		editor._close_dialog.custom_action.emit(&"discard")
	# If quit was not accepted, the process must fail rather than hang. Do not
	# leave a suspended coroutine waiting for a frame that quit will suppress.
	var watchdog:=Timer.new()
	watchdog.one_shot=true
	watchdog.wait_time=0.5
	watchdog.timeout.connect(func() -> void:
		printerr("STUDIO_QUIT_PROBE did not exit")
		get_tree().quit(1))
	add_child(watchdog)
	watchdog.start()
