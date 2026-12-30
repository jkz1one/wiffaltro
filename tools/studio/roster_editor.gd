extends Control
## Studio's own entry point. No SeasonApp, owner, shop or settlement callback.
const Roster = preload("res://studio/roster_document.gd")
const PitchEditor = preload("res://studio/pitch_editor.gd")
const EconomyEditor = preload("res://studio/economy_editor.gd")
const WorkspaceEditor = preload("res://studio/workspace_editor.gd")
const VenueEditor = preload("res://studio/venue_editor.gd")
const LeagueEditor = preload("res://studio/league_editor.gd")

var document: Dictionary
var baseline: Dictionary
var selected_id := ""
var _search: LineEdit
var _players: ItemList
var _details: VBoxContainer
var _ratings: Dictionary = {}
var _identity: Label
var _pitch_list: Label
var _display_name: LineEdit
var _bat_hand: OptionButton
var _throw_hand: OptionButton
var _switch: CheckButton
var _capacity: SpinBox
var _active_pitches: OptionButton
var _available_pitches: OptionButton
var _mastery: SpinBox
var _remove_pitch: Button
var _move_up: Button
var _move_down: Button
var _add_pitch: Button
var _selected_recipe := ""
var _pitch_options: Dictionary = {}
var _notice: Label
var _revisions: OptionButton
var _undo: Button
var _play: Button
var _saved_fingerprint := ""
var _updating := false
var _catalog_rows: Dictionary = {}
var _history: Array[Dictionary] = []
var _shell: PanelContainer
var _lab: PitchBatLab
var _pitch_editor: Control
var _economy_editor: Control
var _workspace_editor: Control
var _venue_editor: Control
var _league_editor: Control
var _module_picker: OptionButton
var _draft_status: Label
var _close_dialog: ConfirmationDialog
var _prior_auto_quit := true


func _enter_tree() -> void:
	_prior_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().auto_accept_quit = _prior_auto_quit


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(_close_dialog):
		_request_close()


func _ready() -> void:
	theme = ClubhouseTheme.create()
	_catalog_rows = Roster.catalog()
	_pitch_options = Roster.pitch_options()
	baseline = Roster.new_document()
	document = baseline.duplicate(true)
	_saved_fingerprint = Roster.encode(document)
	_build()
	_refresh_players()
	_refresh_revisions()
	if not Roster.studio_storage_admitted() or document.is_empty():
		_message("Studio could not admit the separate authored project.")
		_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_play.disabled = true


func _label(parent: Node, text: String, font_size: int = 18) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(result)
	return result


func _button(parent: Node, name_text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = name_text
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build() -> void:
	_shell = PanelContainer.new()
	_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel", ClubhouseTheme.surface(false, 16))
	add_child(_shell)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	_shell.add_child(main)
	var header := HBoxContainer.new()
	main.add_child(header)
	_label(header, "WIFFALTRO  /  STUDIO", 30)
	_module_picker=OptionButton.new()
	for label: String in ["Roster","Pitch Lab","Economy","Workspace","Venue Lab","Leagues"]:_module_picker.add_item(label)
	_module_picker.item_selected.connect(_select_module)
	header.add_child(_module_picker)
	_draft_status = _label(main, "", 16)
	var body := HSplitContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 215
	body.add_child(left)
	_search = LineEdit.new()
	_search.placeholder_text = "Search players"
	_search.text_changed.connect(func(_value: String) -> void: _refresh_players())
	left.add_child(_search)
	_players = ItemList.new()
	_players.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_players.item_selected.connect(_choose)
	left.add_child(_players)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_details)
	_identity = _label(_details, "", 26)
	_label(_details, "Career starting ratings   /   1–10", 16)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_child(grid)
	for field: String in SeasonPlayerCatalog.STATS:
		_label(grid, field.capitalize())
		var spin := SpinBox.new()
		spin.min_value = 1
		spin.max_value = SeasonPlayerCatalog.STAT_CAP
		spin.step = 1
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.custom_minimum_size.x = 90
		spin.value_changed.connect(_edit)
		_ratings[field] = spin
		grid.add_child(spin)
	_label(_details, "PLAYER IDENTITY", 16)
	var identity_grid := GridContainer.new()
	identity_grid.columns = 2
	_details.add_child(identity_grid)
	_label(identity_grid, "Display name")
	_display_name = LineEdit.new()
	_display_name.max_length = 40
	_display_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_display_name.text_submitted.connect(func(_text: String) -> void: _edit_identity())
	_display_name.focus_exited.connect(_edit_identity)
	identity_grid.add_child(_display_name)
	_label(identity_grid, "Bats")
	_bat_hand = _hand_picker(identity_grid)
	_label(identity_grid, "Throws")
	_throw_hand = _hand_picker(identity_grid)
	_label(identity_grid, "Switch hitting")
	_switch = CheckButton.new()
	_switch.toggled.connect(func(_value: bool) -> void: _edit_identity())
	identity_grid.add_child(_switch)
	_label(_details, "STARTING REPERTOIRE", 16)
	_pitch_list = _label(_details, "", 16)
	var capacity_row := HBoxContainer.new()
	_details.add_child(capacity_row)
	_label(capacity_row, "Pitch capacity")
	_capacity = SpinBox.new()
	_capacity.min_value = 1
	_capacity.max_value = 8
	_capacity.step = 1
	_capacity.value_changed.connect(func(_value: float) -> void: _edit_identity())
	capacity_row.add_child(_capacity)
	_active_pitches = OptionButton.new()
	_active_pitches.fit_to_longest_item = false
	_active_pitches.item_selected.connect(_choose_recipe)
	_details.add_child(_active_pitches)
	var mastery_row := HBoxContainer.new()
	_details.add_child(mastery_row)
	_label(mastery_row, "Selected mastery")
	_mastery = SpinBox.new()
	_mastery.min_value = 1
	_mastery.max_value = SeasonDevelopment.PITCH_CAP
	_mastery.step = 1
	_mastery.value_changed.connect(_edit_mastery)
	mastery_row.add_child(_mastery)
	var order_row := HBoxContainer.new()
	_details.add_child(order_row)
	_move_up = _button(order_row, "Move up", _move_recipe.bind(-1))
	_move_down = _button(order_row, "Move down", _move_recipe.bind(1))
	_remove_pitch = _button(order_row, "Remove", _remove_recipe)
	_available_pitches = OptionButton.new()
	_available_pitches.fit_to_longest_item = false
	_details.add_child(_available_pitches)
	_add_pitch = _button(_details, "Add selected conventional pitch", _add_recipe)
	var actions := HBoxContainer.new()
	_details.add_child(actions)
	_undo = _button(actions, "Undo", _undo_edit)
	_button(actions, "Revert player", _revert)
	_play = _button(_details, "Test on field", _open_preview)
	ClubhouseTheme.primary(_play)
	var revision_row := HBoxContainer.new()
	main.add_child(revision_row)
	var save := _button(revision_row, "Save revision", _save)
	ClubhouseTheme.primary(save)
	_revisions = OptionButton.new()
	_revisions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_revisions.fit_to_longest_item = false
	revision_row.add_child(_revisions)
	_button(revision_row, "Open revision", _open_saved)
	_notice = _label(main, "", 16)
	_close_dialog = ConfirmationDialog.new()
	_close_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	_close_dialog.title = "Unsaved Studio draft"
	_close_dialog.dialog_text = "Save this draft before closing? Your Career saves are separate."
	_close_dialog.ok_button_text = "Save & close"
	_close_dialog.cancel_button_text = "Cancel"
	_close_dialog.add_button("Discard draft & close", false, &"discard")
	_close_dialog.confirmed.connect(_save_and_close)
	_close_dialog.custom_action.connect(_close_action)
	_close_dialog.about_to_popup.connect(func() -> void:
		_close_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_close_dialog)
	_update_draft_status()
	_message("Select a player. Edits are isolated until you intentionally save a Studio revision.")


func _hand_picker(parent: Node) -> OptionButton:
	var picker := OptionButton.new()
	picker.add_item("Right")
	picker.add_item("Left")
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(func(_index: int) -> void: _edit_identity())
	parent.add_child(picker)
	return picker


func _message(text: String) -> void:
	_notice.text = text


func _dirty() -> bool:
	return not document.is_empty() and Roster.encode(document) != _saved_fingerprint


func _update_draft_status() -> void:
	_draft_status.text = "ROSTER  /  %s  /  Career saves are separate" % (
		"UNSAVED CHANGES" if _dirty() else "NO UNSAVED CHANGES")
	_draft_status.add_theme_color_override("font_color",
		ClubhouseTheme.GOLD if _dirty() else ClubhouseTheme.PAPER)


func _request_close() -> void:
	if is_instance_valid(_league_editor):
		_league_editor.request_return()
		return
	if is_instance_valid(_venue_editor):
		_venue_editor.request_return()
		return
	if is_instance_valid(_workspace_editor):
		_workspace_editor.request_return()
		return
	if is_instance_valid(_economy_editor):
		_economy_editor.request_return()
		return
	if is_instance_valid(_pitch_editor):
		_pitch_editor.request_return()
		return
	if _close_dialog.visible:
		return
	if _dirty():
		_close_dialog.popup_centered(Vector2i(470, 195))
		return
	_finish_close()


func _save_and_close() -> void:
	if _save_revision():
		_finish_close()
	else:
		# Failed writes must not discard authoring work, even after pressing OK.
		if is_instance_valid(_lab):
			_close_preview()
		_close_dialog.popup_centered.call_deferred(Vector2i(470, 195))


func _close_action(action: StringName) -> void:
	if action == &"discard" and _close_dialog.visible:
		_finish_close()


func _finish_close() -> void:
	if is_instance_valid(_lab):
		_close_preview()
	get_tree().quit()


func _refresh_players() -> void:
	var query := _search.text.strip_edges().to_lower()
	_players.clear()
	var chosen := -1
	for id: String in SeasonPlayerCatalog.ids():
		if not _catalog_rows.has(id):
			continue
		var row: Dictionary = _catalog_rows[id]
		var shown: String = document.get("details", {}).get(id, row).name
		if not query.is_empty() and not (query in row.name.to_lower() or query in shown.to_lower() or query in id):
			continue
		var changed: bool = document.get("changes", {}).has(id) or document.get("details", {}).has(id)
		_players.add_item(shown + ("  *" if changed else ""))
		var index := _players.item_count - 1
		_players.set_item_metadata(index, id)
		if id == selected_id:
			chosen = index
	if chosen < 0 and _players.item_count > 0:
		chosen = 0
	if chosen >= 0:
		_players.select(chosen)
		_choose(chosen)
	else:
		selected_id = ""
		_refresh_details()


func _choose(index: int) -> void:
	var id := str(_players.get_item_metadata(index))
	if id != selected_id:
		_selected_recipe = ""
	selected_id = id
	_refresh_details()


func _refresh_details() -> void:
	_updating = true
	var profile := Roster.profile(document, selected_id)
	var valid := not profile.is_empty()
	_undo.disabled = _history.is_empty()
	_play.disabled = not valid
	for field: String in SeasonPlayerCatalog.STATS:
		var spin: SpinBox = _ratings[field]
		spin.editable = valid
		if valid:
			spin.value = profile.stats[field]
	_display_name.editable = valid
	_bat_hand.disabled = not valid
	_throw_hand.disabled = not valid
	_switch.disabled = not valid
	_capacity.editable = valid
	var details: Dictionary = Roster.details_for(document, selected_id) if valid else {}
	if valid and not details.is_empty():
		var changed: bool = document.changes.has(selected_id) or document.get("details", {}).has(selected_id)
		_identity.text = details.name + ("  /  Draft" if changed else "  /  Authored")
		_display_name.text = details.name
		_bat_hand.select(details.bats)
		_throw_hand.select(details.throws)
		_switch.button_pressed = details.switch_hitter
		_capacity.value = details.capacity
		_pitch_list.text = "%d / %d pitches   •   Conventional starting catalog" % [details.active.size(),details.capacity]
	else:
		_identity.text = "No matching player"
		_display_name.text = ""
		_pitch_list.text = ""
	_refresh_repertoire(details)
	_updating = false
	_update_draft_status()


func _refresh_repertoire(details: Dictionary) -> void:
	_active_pitches.clear()
	_available_pitches.clear()
	if details.is_empty():
		_active_pitches.disabled = true
		_available_pitches.disabled = true
		_mastery.editable = false
		_remove_pitch.disabled = true
		_move_up.disabled = true
		_move_down.disabled = true
		_add_pitch.disabled = true
		return
	if not details.active.has(_selected_recipe):
		_selected_recipe = details.active[0]
	for recipe: String in details.active:
		_active_pitches.add_item(_pitch_options[recipe] + "   Lv " + str(details.mastery[recipe]))
		_active_pitches.set_item_metadata(_active_pitches.item_count - 1, recipe)
	var active_index: int = details.active.find(_selected_recipe)
	_active_pitches.select(active_index)
	var ids: Array = _pitch_options.keys()
	ids.sort()
	for recipe: String in ids:
		if details.active.has(recipe):
			continue
		_available_pitches.add_item(_pitch_options[recipe])
		_available_pitches.set_item_metadata(_available_pitches.item_count - 1, recipe)
	_active_pitches.disabled = false
	_available_pitches.disabled = _available_pitches.item_count == 0 or details.active.size() >= details.capacity
	_mastery.editable = true
	_mastery.value = details.mastery[_selected_recipe]
	_remove_pitch.disabled = details.active.size() <= 1
	_move_up.disabled = active_index <= 0
	_move_down.disabled = active_index >= details.active.size() - 1
	_add_pitch.disabled = _available_pitches.disabled


func _choose_recipe(index: int) -> void:
	if _updating:
		return
	_selected_recipe = str(_active_pitches.get_item_metadata(index))
	_refresh_details()


func _edit_identity() -> void:
	if _updating or selected_id.is_empty():
		return
	var details := Roster.details_for(document,selected_id)
	if details.is_empty():
		return
	details.name = _display_name.text.strip_edges()
	details.bats = _bat_hand.selected
	details.throws = _throw_hand.selected
	details.switch_hitter = _switch.button_pressed
	details.capacity = int(_capacity.value)
	_apply_details(details)


func _apply_details(details: Dictionary) -> void:
	if details == Roster.details_for(document,selected_id):
		return
	var next := Roster.set_details(document,selected_id,details)
	if next.is_empty():
		_refresh_details()
		_message("Edit refused. Use a valid name, unique conventional pitches and sufficient capacity.")
		return
	_apply(next)
	_message("Identity/repertoire draft updated. Authoring only; no Career grants.")


func _edit_mastery(value: float) -> void:
	if _updating or _selected_recipe.is_empty():
		return
	var details := Roster.details_for(document,selected_id)
	if details.is_empty() or not details.mastery.has(_selected_recipe):
		return
	details.mastery[_selected_recipe] = int(value)
	_apply_details(details)


func _add_recipe() -> void:
	if _available_pitches.selected < 0 or _available_pitches.disabled:
		return
	var details := Roster.details_for(document,selected_id)
	if details.is_empty():
		return
	var id := str(_available_pitches.get_item_metadata(_available_pitches.selected))
	details.active.append(id)
	details.mastery[id] = 1
	_selected_recipe = id
	_apply_details(details)


func _remove_recipe() -> void:
	var details := Roster.details_for(document,selected_id)
	if details.is_empty() or details.active.size() <= 1 or not details.active.has(_selected_recipe):
		return
	var index: int = details.active.find(_selected_recipe)
	details.active.remove_at(index)
	details.mastery.erase(_selected_recipe)
	_selected_recipe = details.active[mini(index,details.active.size()-1)]
	_apply_details(details)


func _move_recipe(direction: int) -> void:
	var details := Roster.details_for(document,selected_id)
	if details.is_empty():
		return
	var index: int = details.active.find(_selected_recipe)
	var other: int = index + direction
	if index < 0 or other < 0 or other >= details.active.size():
		return
	var swap: String = details.active[other]
	details.active[other] = _selected_recipe
	details.active[index] = swap
	_apply_details(details)


func _apply(next: Dictionary) -> void:
	if next.is_empty() or next == document:
		return
	_history.append(document.duplicate(true))
	if _history.size() > 100:
		_history.pop_front()
	document = next
	_refresh_players()


func _edit(_value: float) -> void:
	if _updating or selected_id.is_empty():
		return
	var stats: Dictionary = {}
	for field: String in SeasonPlayerCatalog.STATS:
		stats[field] = int(_ratings[field].value)
	_apply(Roster.set_stats(document, selected_id, stats))
	_message("Draft updated. No Career or authored source has been changed.")


func _undo_edit() -> void:
	if _history.is_empty():
		return
	document = _history.pop_back()
	_refresh_players()
	_message("Last draft change undone.")


func _revert() -> void:
	if selected_id.is_empty():
		return
	_apply(Roster.revert_player(document, selected_id))
	_message("Player reverted to all authored starting values.")


func _refresh_revisions() -> void:
	_revisions.clear()
	_revisions.add_item("Choose saved revision")
	for id: String in Roster.revisions():
		var saved := Roster.open_revision(id)
		var names: PackedStringArray = []
		var changed_ids: Array = saved.changes.keys()
		for changed_id: String in saved.get("details", {}):
			if not changed_ids.has(changed_id):
				changed_ids.append(changed_id)
		changed_ids.sort()
		for player_id: String in changed_ids.slice(0, 2):
			names.append(saved.get("details", {}).get(player_id,_catalog_rows[player_id]).name)
		var label_text := "Authored baseline" if names.is_empty() else ", ".join(names)
		if changed_ids.size() > 2:
			label_text += " +%d" % (changed_ids.size() - 2)
		_revisions.add_item(label_text + "  /  " + id.substr(0, 8))
		_revisions.set_item_metadata(_revisions.item_count - 1, id)


func _save() -> void:
	_save_revision()


func _save_revision() -> bool:
	var path := Roster.save_revision(document)
	if path.is_empty():
		_message("Save refused. Existing revisions and Career saves are unchanged.")
		return false
	_saved_fingerprint = Roster.encode(document)
	_refresh_revisions()
	_update_draft_status()
	_message("Saved immutable Studio revision " + path.get_file().get_basename().substr(0, 12))
	return true


func _open_saved() -> void:
	if _revisions.selected <= 0:
		return
	var candidate := Roster.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():
		_message("Revision missing, stale or invalid.")
		return
	_apply(candidate)
	_saved_fingerprint = Roster.encode(candidate)
	_update_draft_status()
	_message("Opened saved Studio revision. Undo returns to your previous draft.")


func _open_pitch_editor() -> void:
	if is_instance_valid(_league_editor) or is_instance_valid(_venue_editor) or is_instance_valid(_workspace_editor) or is_instance_valid(_economy_editor) or is_instance_valid(_pitch_editor) or is_instance_valid(_lab) or not Roster.studio_storage_admitted():return
	_shell.hide()
	_pitch_editor=PitchEditor.new()
	_pitch_editor.roster_draft=document.duplicate(true)
	_pitch_editor.player_id=selected_id
	_pitch_editor.return_requested.connect(_close_pitch_editor)
	add_child(_pitch_editor)

func _close_pitch_editor()->void:
	if not is_instance_valid(_pitch_editor):return
	_pitch_editor.queue_free()
	_pitch_editor=null
	_shell.show()
	_module_picker.select(0)
	_message("Returned from Pitch Lab. Roster draft unchanged.")


func _open_economy_editor()->void:
	if is_instance_valid(_league_editor) or is_instance_valid(_venue_editor) or is_instance_valid(_workspace_editor) or is_instance_valid(_economy_editor) or is_instance_valid(_pitch_editor) or is_instance_valid(_lab) or not Roster.studio_storage_admitted():return
	_shell.hide()
	_economy_editor=EconomyEditor.new()
	_economy_editor.return_requested.connect(_close_economy_editor)
	add_child(_economy_editor)

func _close_economy_editor()->void:
	if not is_instance_valid(_economy_editor):return
	_economy_editor.queue_free();_economy_editor=null
	_shell.show();_module_picker.select(0)
	_message("Returned from Price Lab. Roster draft unchanged.")


func _open_workspace_editor()->void:
	if is_instance_valid(_league_editor) or is_instance_valid(_venue_editor) or is_instance_valid(_workspace_editor) or is_instance_valid(_economy_editor) or is_instance_valid(_pitch_editor) or is_instance_valid(_lab) or not Roster.studio_storage_admitted():return
	_shell.hide();_workspace_editor=WorkspaceEditor.new()
	_workspace_editor.current_roster=document.duplicate(true);_workspace_editor.player_id=selected_id
	_workspace_editor.return_requested.connect(_close_workspace_editor);add_child(_workspace_editor)

func _close_workspace_editor()->void:
	if not is_instance_valid(_workspace_editor):return
	_workspace_editor.queue_free();_workspace_editor=null;_shell.show()
	_module_picker.select(0)
	_message("Returned from Workspace. Roster draft unchanged.")


func _select_module(index: int)->void:
	match index:
		1:_open_pitch_editor()
		2:_open_economy_editor()
		3:_open_workspace_editor()
		4:_open_venue_editor()
		5:_open_league_editor()

func _open_venue_editor()->void:
	if is_instance_valid(_league_editor) or is_instance_valid(_venue_editor) or is_instance_valid(_workspace_editor) or is_instance_valid(_economy_editor) or is_instance_valid(_pitch_editor) or is_instance_valid(_lab) or not Roster.studio_storage_admitted():return
	_shell.hide();_venue_editor=VenueEditor.new()
	_venue_editor.roster_draft=document.duplicate(true);_venue_editor.player_id=selected_id
	_venue_editor.return_requested.connect(_close_venue_editor);add_child(_venue_editor)

func _close_venue_editor()->void:
	if not is_instance_valid(_venue_editor):return
	_venue_editor.queue_free();_venue_editor=null;_shell.show();_module_picker.select(0)
	_message("Returned from Venue Lab. Roster draft unchanged.")


func _open_league_editor()->void:
	if is_instance_valid(_league_editor) or is_instance_valid(_venue_editor) or is_instance_valid(_workspace_editor) or is_instance_valid(_economy_editor) or is_instance_valid(_pitch_editor) or is_instance_valid(_lab) or not Roster.studio_storage_admitted():return
	_shell.hide();_league_editor=LeagueEditor.new()
	_league_editor.return_requested.connect(_close_league_editor);add_child(_league_editor)

func _close_league_editor()->void:
	if not is_instance_valid(_league_editor):return
	_league_editor.queue_free();_league_editor=null;_shell.show();_module_picker.select(0)
	_message("Returned from Rules Lab. Roster draft unchanged.")


func _open_preview() -> void:
	if _lab != null or not Roster.studio_storage_admitted():
		return
	var match_state := Roster.exhibition(document, selected_id)
	if match_state == null:
		_message("The test roster could not be assembled.")
		return
	_shell.hide()
	_lab = PitchBatLab.new()
	_lab._configured_match = match_state
	_lab._player_home = true
	_lab._managed_match = true
	_lab.menu_exit_requested.connect(_close_preview)
	_lab.match_return_requested.connect(_close_preview)
	add_child(_lab)
	if _lab._match_state != match_state:
		_close_preview()
		_message("Preview could not start; draft unchanged.")
		return
	# Exact lab input/physics, no career persistence or reward wiring.
	var layer := CanvasLayer.new()
	layer.layer = 20
	_lab.add_child(layer)
	var back := Button.new()
	back.text = "Return to Studio"
	back.position = Vector2(12, 12)
	back.theme = theme
	back.pressed.connect(_close_preview)
	layer.add_child(back)


func _close_preview() -> void:
	if not is_instance_valid(_lab):
		return
	remove_child(_lab)
	_lab.queue_free()
	_lab = null
	_shell.show()
	_message("Returned from disposable field preview. Draft retained; no career result recorded.")
