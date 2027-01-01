extends Control
signal return_requested
const Workspace=preload("res://studio/workspace_document.gd")
const SourceCandidate=preload("res://studio/source_candidate.gd")
const Roster=preload("res://studio/roster_document.gd")
const Pitch=preload("res://studio/pitch_document.gd")
const Economy=preload("res://studio/economy_document.gd")
const Venue=preload("res://studio/venue_document.gd")
const League=preload("res://studio/league_document.gd")
const DOMAINS=["roster","pitch","economy","venue","league"]
var current_roster: Dictionary={}
var player_id: String=""
var document: Dictionary={}
var _saved: String=""
var _pickers: Dictionary={}
var _loaded: Dictionary={}
var _revision_captions: Dictionary={}
var _history: Array[Dictionary]=[]
var _updating:=false
var _shell: PanelContainer
var _status: Label
var _notice: Label
var _diff: VBoxContainer
var _revisions: OptionButton
var _preview: Button
var _return_dialog: ConfirmationDialog
var _import_dialog: FileDialog
var _lab: PitchBatLab

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);theme=ClubhouseTheme.create()
	var baseline:=Workspace.baseline()
	document=Workspace.create_v2(current_roster,baseline.get("pitch"),baseline.get("economy"),baseline.get("venue"),baseline.get("league"))
	if document.is_empty():document=baseline
	_saved=Workspace.encode(baseline)
	_build();_refresh_selectors();_refresh_diff();_refresh_revisions()

func _label(parent: Node,value: String,font_size: int=18)->Label:
	var label:=Label.new();label.text=value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label);return label

func _button(parent: Node,value: String,action: Callable)->Button:
	var button:=Button.new();button.text=value;button.custom_minimum_size.y=36;button.pressed.connect(action);parent.add_child(button);return button

func _build()->void:
	_shell=PanelContainer.new();_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,12));add_child(_shell)
	var layout:=VBoxContainer.new();_shell.add_child(layout)
	var header:=HBoxContainer.new();layout.add_child(header)
	_label(header,"WORKSPACE  /  CONTENT REVIEW",24);_button(header,"Return to roster",request_return)
	_status=_label(layout,"",14)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;layout.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(content)
	_label(content,"Choose baselines or saved draft revisions. Field preview applies roster, pitch and yard changes. Price and payout proposals stay separate from gameplay. Nothing is published.",15)
	var fields:=GridContainer.new();fields.columns=2;content.add_child(fields)
	for domain: String in DOMAINS:
		_label(fields,domain.capitalize(),16)
		var picker:=OptionButton.new();picker.fit_to_longest_item=false;picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		picker.item_selected.connect(_select_component.bind(domain));_pickers[domain]=picker;fields.add_child(picker)
	var actions:=HBoxContainer.new();content.add_child(actions)
	_button(actions,"Undo",_undo)
	_preview=_button(actions,"Preview combined field",_open_field);ClubhouseTheme.primary(_preview)
	var release:=HBoxContainer.new();content.add_child(release)
	_button(release,"Export roster source review",_compile_source_review)
	_button(release,"Show source reviews",_show_source_reviews)
	var review_help:=_label(content,"Export ratings, names and handedness for any number of players. Remove pitch, price, league and park edits from this workspace before exporting. A separate playable preview currently supports one rating change. Your game stays unchanged.",14)
	review_help.name="RosterReviewHelp"
	_label(content,"CHANGE REVIEW",18)
	_diff=VBoxContainer.new();content.add_child(_diff)
	var revisions:=HBoxContainer.new();layout.add_child(revisions)
	var save:=_button(revisions,"Save portable workspace",_save);ClubhouseTheme.primary(save)
	_revisions=OptionButton.new();_revisions.fit_to_longest_item=false;_revisions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;revisions.add_child(_revisions)
	_button(revisions,"Open",_open_saved)
	var transfer:=HBoxContainer.new();layout.add_child(transfer)
	_button(transfer,"Import workspace JSON",func()->void:_import_dialog.popup_centered_ratio(0.8))
	_button(transfer,"Show saved workspaces",_show_folder)
	_notice=_label(layout,"",14)
	_import_dialog=FileDialog.new();_import_dialog.title="Import a Studio workspace proposal"
	_import_dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE;_import_dialog.access=FileDialog.ACCESS_FILESYSTEM
	_import_dialog.filters=PackedStringArray(["*.json ; Studio workspace JSON"])
	_import_dialog.file_selected.connect(_import_path);add_child(_import_dialog)
	_return_dialog=ConfirmationDialog.new();_return_dialog.title="Unsaved workspace"
	_return_dialog.dialog_text="Save the combined workspace before returning?"
	_return_dialog.ok_button_text="Save & return";_return_dialog.cancel_button_text="Cancel"
	_return_dialog.add_button("Discard & return",false,&"discard")
	_return_dialog.confirmed.connect(_save_and_return)
	_return_dialog.custom_action.connect(func(action: StringName)->void:
		if action==&"discard" and _return_dialog.visible:return_requested.emit())
	_return_dialog.about_to_popup.connect(func()->void:_return_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_return_dialog)

func _domain_revisions(domain: String)->Array[String]:
	if domain=="roster":return Roster.revisions()
	if domain=="pitch":return Pitch.revisions()
	if domain=="venue":return Venue.revisions()
	if domain=="league":return League.revisions()
	return Economy.revisions()

func _domain_open(domain: String,id: String)->Dictionary:
	if domain=="roster":return Roster.open_revision(id)
	if domain=="pitch":return Pitch.open_revision(id)
	if domain=="venue":return Venue.open_revision(id)
	if domain=="league":return League.open_revision(id)
	return Economy.open_revision(id)

# A caption is presentation only. The full content-addressed ID remains
# the OptionButton metadata and the existing revision reader revalidates it.
static func _revision_caption(changes: Array[Dictionary],id: String)->String:
	var suffix: String=" / "+id.substr(0,8)
	if changes.is_empty():return "Authored baseline"+suffix
	var first: Dictionary=changes[0]
	var name_text: String=first.name
	if first.domain=="Leagues":
		var parts: PackedStringArray=name_text.split(":")
		if parts.size()==2:name_text=parts[0].capitalize()+(" Base" if parts[1]=="0" else " D"+parts[1])
	var field: String=first.field
	var caption: String=name_text+" · "+str({
		"nominal_velocity_mps":"Release speed","nominal_spin_rpm":"Spin",
		"perforation_influence":"Hole influence","instability_strength":"Instability",
		"instability_frequency_hz":"Instability frequency","control_difficulty":"Command difficulty",
		"execution_difficulty":"Execution difficulty","stamina_cost":"Stamina cost",
		"bats":"Batting hand","throws":"Throwing hand","switch_hitter":"Switch hitting",
		"capacity":"Pitch capacity","active":"Pitch repertoire","mastery":"Pitch mastery",
		"receiver":"Backstop chair","cone_site":"Cone position","chair_site":"Lawn chair position",
		"chair_yaw":"Chair rotation","cleared":"Practice yard","win_delta":"Win reward adjustment","loss_delta":"Loss reward adjustment"
	}.get(field,field.capitalize()))
	if field in ["bats","throws"]:
		caption+=" "+("Left" if int(first.after)==PlayerDefinition.Handedness.LEFT else "Right")
	elif field=="name":caption+=" → "+str(first.after).left(24)
	elif typeof(first.before)==TYPE_BOOL and typeof(first.after)==TYPE_BOOL:
		caption+=" "+("On" if first.after else "Off")
	elif typeof(first.before) in [TYPE_INT,TYPE_FLOAT] and typeof(first.after) in [TYPE_INT,TYPE_FLOAT]:
		caption+=" "+String.num(float(first.before),2)+"→"+String.num(float(first.after),2)
	if changes.size()>1:caption+=" +%d"%(changes.size()-1)
	return caption+suffix

func _component_caption(domain: String,id: String,saved: Dictionary,base: Dictionary)->String:
	var key: String=domain+":"+id
	if not _revision_captions.has(key):
		var candidate:=base.duplicate()
		candidate[domain]=saved
		_revision_captions[key]=_revision_caption(Workspace.diff(candidate),id)
	return _revision_captions[key]

func _refresh_selectors()->void:
	_updating=true
	var base:=Workspace.baseline()
	for domain: String in DOMAINS:
		var picker: OptionButton=_pickers[domain]
		picker.clear()
		# First row is the exact current component (including imported
		# components that may not exist in any independent revision browser).
		picker.add_item("Workspace component");picker.set_item_metadata(0,"component")
		picker.add_item("Authored baseline");picker.set_item_metadata(1,"baseline")
		if domain=="roster":
			picker.add_item("Current roster draft");picker.set_item_metadata(2,"current")
		for id: String in _domain_revisions(domain):
			var saved:=_domain_open(domain,id)
			if saved.is_empty():continue
			picker.add_item(_component_caption(domain,id,saved,base))
			picker.set_item_metadata(picker.item_count-1,id)
		picker.select(1 if not document.has(domain) or document.get(domain)==base.get(domain) else 0)
	_updating=false

func _select_component(index: int,domain: String)->void:
	if _updating:return
	var choice: String=str(_pickers[domain].get_item_metadata(index))
	if choice=="component":return
	var component: Dictionary
	if choice=="baseline":component=Workspace.baseline()[domain]
	elif choice=="current" and domain=="roster":component=current_roster
	else:component=_domain_open(domain,choice)
	if component.is_empty():_notice.text="Missing or stale component.";_refresh_selectors();return
	var candidate:=document.duplicate(true) if document.has(domain) else Workspace.extend(document)
	if candidate.is_empty():_notice.text="Workspace upgrade refused.";return
	candidate[domain]=component
	_apply(Workspace.validate(candidate))

func _dirty()->bool:
	return not document.is_empty() and Workspace.encode(document)!=_saved

func _apply(candidate: Dictionary)->void:
	if candidate.is_empty():_notice.text="Workspace refused: incompatible or stale source.";_refresh_selectors();return
	if candidate!=document:
		_history.append(document.duplicate(true))
		if _history.size()>100:_history.pop_front()
		document=candidate
	_refresh_selectors();_refresh_diff()

func _undo()->void:
	if _history.is_empty():return
	document=_history.pop_back();_refresh_selectors();_refresh_diff()

func _refresh_diff()->void:
	for child: Node in _diff.get_children():_diff.remove_child(child);child.queue_free()
	var changes:=Workspace.diff(document)
	_status.text="%d CHANGES / %s / Game unchanged"%[changes.size(),"UNSAVED" if _dirty() else "SAVED OR BASELINE"]
	_status.add_theme_color_override("font_color",ClubhouseTheme.GOLD if _dirty() else ClubhouseTheme.PAPER)
	if changes.is_empty():_label(_diff,"No authored changes in this workspace.",16)
	for row: Dictionary in changes:
		var box:=PanelContainer.new();box.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,8));_diff.add_child(box)
		var content:=VBoxContainer.new();box.add_child(content)
		_label(content,"%s / %s / %s"%[row.domain,row.name,row.field],16)
		_label(content,"%s → %s"%[JSON.stringify(row.before),JSON.stringify(row.after)],15)
	_preview.disabled=document.is_empty() or player_id.is_empty() or not Roster.studio_storage_admitted()

func _refresh_revisions()->void:
	_revisions.clear();_revisions.add_item("Choose workspace")
	for id: String in Workspace.revisions():
		var saved:=Workspace.open_revision(id)
		if saved.is_empty():continue
		_revisions.add_item(_revision_caption(Workspace.diff(saved),id))
		_revisions.set_item_metadata(_revisions.item_count-1,id)

func _save()->void:
	_save_revision()

func _save_revision()->bool:
	var path:=Workspace.save_revision(document)
	if path.is_empty():_notice.text="Save refused; proposal retained.";return false
	_saved=Workspace.encode(document);_refresh_revisions();_refresh_diff()
	_notice.text="Saved portable JSON "+path.get_file();return true

func _open_saved()->void:
	if _revisions.selected<=0:return
	var candidate:=Workspace.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():_notice.text="Missing or stale workspace.";return
	_apply(candidate);_saved=Workspace.encode(document);_refresh_diff();_notice.text="Opened exact workspace."

func _import_path(path: String)->void:
	if not Roster.studio_storage_admitted() or path.get_extension().to_lower()!="json":
		_notice.text="Choose a workspace JSON file.";return
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>Workspace.MAX_BYTES:
		_notice.text="Workspace file unavailable or too large.";return
	var content:=f.get_as_text();f.close()
	var candidate:=Workspace.decode(content)
	if candidate.is_empty():_notice.text="Not a compatible Studio workspace proposal.";return
	_apply(candidate);_notice.text="Imported validated proposal. Save to retain it."

func _compile_source_review()->void:
	var candidate:=SourceCandidate.compile(document)
	if not candidate.ok:
		match str(candidate.error):
			"Mixed or unsupported draft domains stay in Workspace; nothing was compiled.": _notice.text="Only roster ratings, names and handedness can be exported for review. Keep other edits in a saved workspace."
			"Unsupported roster field stays in Workspace; nothing was compiled.": _notice.text="This roster edit can be saved and tested here, but cannot be exported for review yet."
			"No valid changes to compile.": _notice.text="Make a supported roster change before exporting."
			_: _notice.text=candidate.error
		return
	var path:=SourceCandidate.save(document)
	if path.is_empty():_notice.text="Source review refused; Workspace unchanged.";return
	_notice.text="Saved source review "+path.get_file().get_basename().substr(0,12)+". Nothing was published."

func _show_source_reviews()->void:
	if not Roster.studio_storage_admitted():return
	var path:=ProjectSettings.globalize_path(SourceCandidate.ROOT)
	if not DirAccess.dir_exists_absolute(path):_notice.text="Export a roster source review first.";return
	if OS.shell_open(path)!=OK:_notice.text="Could not open source review folder."

func _show_folder()->void:
	if not Roster.studio_storage_admitted():return
	var path:=ProjectSettings.globalize_path(Workspace.ROOT)
	if not DirAccess.dir_exists_absolute(path):_notice.text="Save a workspace first.";return
	if OS.shell_open(path)!=OK:_notice.text="Could not open workspace folder."

func _open_field()->void:
	if is_instance_valid(_lab) or _preview.disabled:return
	var trial:=Workspace.field_trial(document,player_id)
	var state: MatchState=trial.get("state")
	if state==null:_notice.text="Combined field preview could not be created.";return
	_shell.hide();_lab=PitchBatLab.new();_lab._configured_match=state;_lab._stadium_ledger=trial.get("ledger");_lab._player_home=true;_lab._managed_match=true
	_lab.menu_exit_requested.connect(_close_field);_lab.match_return_requested.connect(_close_field)
	add_child(_lab)
	if _lab._match_state!=state or trial.has("ledger") and not _lab.has_meta("stadium_property"):_close_field();_notice.text="Field preview refused.";return
	var layer:=CanvasLayer.new();layer.layer=20;_lab.add_child(layer)
	var back:=Button.new();back.text="Return to Workspace";back.position=Vector2(12,12);back.theme=theme
	back.pressed.connect(_close_field);layer.add_child(back)

func _close_field()->void:
	if not is_instance_valid(_lab):return
	remove_child(_lab);_lab.queue_free();_lab=null;_shell.show()
	_notice.text="Returned from combined field. Proposal unchanged."

func request_return()->void:
	if is_instance_valid(_lab):_close_field();return
	if _return_dialog.visible:return
	if _dirty():_return_dialog.popup_centered(Vector2i(470,195))
	else:return_requested.emit()

func _save_and_return()->void:
	if _save_revision():return_requested.emit()
	else:_return_dialog.popup_centered.call_deferred(Vector2i(470,195))
