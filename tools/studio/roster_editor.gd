extends Control
## Studio's own entry point. No SeasonApp, owner, shop or settlement callback.
const Roster = preload("res://studio/roster_document.gd")

var document: Dictionary
var baseline: Dictionary
var selected_id := ""
var _search: LineEdit
var _players: ItemList
var _details: VBoxContainer
var _ratings: Dictionary = {}
var _identity: Label
var _pitch_list: Label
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


func _ready() -> void:
	theme = ClubhouseTheme.create()
	_catalog_rows = Roster.catalog()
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
	_label(main, "WIFFALTRO  /  STUDIO", 30)
	_label(main, "ROSTER  •  Authoring draft  /  Career saves are separate", 16)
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
	_pitch_list = _label(_details, "", 16)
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
	_message("Select a player. Edits are isolated until you intentionally save a Studio revision.")


func _message(text: String) -> void:
	_notice.text = text


func _refresh_players() -> void:
	var query := _search.text.strip_edges().to_lower()
	_players.clear()
	var chosen := -1
	for id: String in SeasonPlayerCatalog.ids():
		if not _catalog_rows.has(id):
			continue
		var row: Dictionary = _catalog_rows[id]
		if not query.is_empty() and not (query in row.name.to_lower() or query in id):
			continue
		_players.add_item(row.name + ("  *" if document.get("changes", {}).has(id) else ""))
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
	selected_id = str(_players.get_item_metadata(index))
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
	if valid:
		var row: Dictionary = _catalog_rows[selected_id]
		_identity.text = row.name + ("  /  Draft" if document.changes.has(selected_id) else "  /  Authored")
		var lines: PackedStringArray = []
		for id: String in profile.active:
			lines.append(id.trim_prefix("pitch.").replace("_", " ").capitalize() + " · Lv " + str(profile.mastery[id]))
		_pitch_list.text = "Bats: %s   Throws: %s   %s\nRepertoire %d / %d\n%s" % [
			"Right" if row.bats == 0 else "Left", "Right" if row.throws == 0 else "Left",
			"Switch hitter" if row.switch_hitter else row.delivery.trim_prefix("delivery.").capitalize(),
			profile.active.size(), profile.capacity, "\n".join(lines)]
	else:
		_identity.text = "No matching player"
		_pitch_list.text = ""
	_updating = false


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
	_apply(Roster.set_stats(document, selected_id, _catalog_rows[selected_id].stats))
	_message("Player reverted to authored starting ratings.")


func _refresh_revisions() -> void:
	_revisions.clear()
	_revisions.add_item("Choose saved revision")
	for id: String in Roster.revisions():
		_revisions.add_item("Revision " + id.substr(0, 12))
		_revisions.set_item_metadata(_revisions.item_count - 1, id)


func _save() -> void:
	var path := Roster.save_revision(document)
	if path.is_empty():
		_message("Save refused. Existing revisions and Career saves are unchanged.")
		return
	_saved_fingerprint = Roster.encode(document)
	_refresh_revisions()
	_message("Saved immutable Studio revision " + path.get_file().get_basename().substr(0, 12))


func _open_saved() -> void:
	if _revisions.selected <= 0:
		return
	var candidate := Roster.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():
		_message("Revision missing, stale or invalid.")
		return
	_apply(candidate)
	_saved_fingerprint = Roster.encode(candidate)
	_message("Opened saved Studio revision. Undo returns to your previous draft.")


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
