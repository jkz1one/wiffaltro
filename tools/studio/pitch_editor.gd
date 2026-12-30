extends Control
## Separate authoring page. No owner, Shop, rewards or game-save API.
signal return_requested
const Tuning=preload("res://studio/pitch_document.gd")
const Roster=preload("res://studio/roster_document.gd")
const LABELS={
	"nominal_velocity_mps":"Release speed (m/s)", "nominal_spin_rpm":"Spin (RPM)",
	"perforation_influence":"Perforation influence", "instability_strength":"Instability strength",
	"instability_frequency_hz":"Instability (Hz)", "control_difficulty":"Command difficulty",
	"execution_difficulty":"Execution difficulty","stamina_cost":"Stamina cost"
}
class TraceChart extends Control:
	var original: Array[Vector3]=[]
	var edited: Array[Vector3]=[]
	func show_traces(base: Array[Vector3],candidate: Array[Vector3])->void:
		original=base.duplicate();edited=candidate.duplicate();queue_redraw()
	func _draw()->void:
		if original.size()<2 or edited.size()<2:return
		var split:=size.x/2
		_draw_projection(Rect2(0,0,split,size.y),false)
		_draw_projection(Rect2(split,0,size.x-split,size.y),true)
	func _draw_projection(area: Rect2,overhead: bool)->void:
		var font:=get_theme_default_font()
		draw_rect(area.grow(-3),ClubhouseTheme.INK)
		draw_string(font,area.position+Vector2(10,22),"TOP / lateral (m)" if overhead else "SIDE / height (m)",HORIZONTAL_ALIGNMENT_LEFT,-1,14,ClubhouseTheme.PAPER)
		var graph:=Rect2(area.position+Vector2(36,34),area.size-Vector2(48,60))
		if graph.size.x<30 or graph.size.y<30:return
		var min_y: float=INF
		var max_y: float=-INF
		var max_depth: float=0.0
		for trace: Array[Vector3] in [original,edited]:
			for p: Vector3 in trace:
				var vertical: float=p.x if overhead else p.y
				min_y=minf(min_y,vertical);max_y=maxf(max_y,vertical);max_depth=maxf(max_depth,p.z)
		if overhead:min_y=minf(min_y,0);max_y=maxf(max_y,0)
		else:min_y=minf(min_y,0)
		var span:=maxf(0.10,max_y-min_y)
		if max_depth<=0:return
		for i: int in range(3):
			var y:=graph.position.y+graph.size.y*i/2.0
			draw_line(Vector2(graph.position.x,y),Vector2(graph.end.x,y),ClubhouseTheme.LINE,1)
			draw_string(font,Vector2(area.position.x+4,y+4),"%.1f"%(max_y-span*i/2.0),HORIZONTAL_ALIGNMENT_LEFT,-1,10,ClubhouseTheme.MUTED)
		draw_string(font,Vector2(graph.position.x,area.end.y-8),"Release",HORIZONTAL_ALIGNMENT_LEFT,-1,10,ClubhouseTheme.MUTED)
		draw_string(font,Vector2(graph.end.x-26,area.end.y-8),"Plate",HORIZONTAL_ALIGNMENT_LEFT,-1,10,ClubhouseTheme.MUTED)
		for index: int in range(2):
			var trace: Array[Vector3]=original if index==0 else edited
			var points:=PackedVector2Array()
			for p: Vector3 in trace:
				var vertical: float=p.x if overhead else p.y
				points.append(Vector2(graph.position.x+graph.size.x*(1-clampf(p.z/max_depth,0,1)),graph.end.y-graph.size.y*(vertical-min_y)/span))
			draw_polyline(points,ClubhouseTheme.MUTED if index==0 else ClubhouseTheme.GOLD,2.0 if index==0 else 3.0,true)

var document: Dictionary={}
var roster_draft: Dictionary={}
var player_id: String=""
var _player_style:=0
var _player_name: String=""
var _player_left:=false
var _mastery: SpinBox
var _lab: PitchBatLab
var _test_field: Button
var selected_id: String=""
var _rows: Dictionary={}
var _saved: String=""
var _history: Array[Dictionary]=[]
var _updating:=false
var _status: Label
var _notice: Label
var _picker: OptionButton
var _left: CheckButton
var _fields: Dictionary={}
var _chart: TraceChart
var _comparison: Label
var _revisions: OptionButton
var _return_dialog: ConfirmationDialog
var _shell: PanelContainer
var _compare: Button
var _undo: Button

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=ClubhouseTheme.create()
	_rows=Tuning.catalog()
	document=Tuning.new_document()
	var player:=Roster.preview_player(roster_draft,player_id)
	if player!=null:
		_player_style=int(player.pitching_style)
		_player_name=player.display_name
		_player_left=player.throws==PlayerDefinition.Handedness.LEFT
	_saved=Tuning.encode(document)
	_build()
	_refresh_picker()
	_refresh_revisions()
	if document.is_empty() or not Roster.studio_storage_admitted():
		_message("Pitch authoring unavailable outside the Studio project.")

func _label(parent: Node,value: String,font_size: int=18)->Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",font_size)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _button(parent: Node,value: String,action: Callable)->Button:
	var button:=Button.new();button.text=value;button.custom_minimum_size.y=36
	button.pressed.connect(action);parent.add_child(button);return button

func _build()->void:
	_shell=PanelContainer.new()
	_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,12))
	add_child(_shell)
	var layout:=VBoxContainer.new();_shell.add_child(layout)
	var header:=HBoxContainer.new();layout.add_child(header)
	_label(header,"PITCH LAB",26)
	_button(header,"Return to roster",request_return)
	_status=_label(layout,"",14)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;layout.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(content)
	_picker=OptionButton.new();_picker.fit_to_longest_item=false
	_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_picker.item_selected.connect(_choose);content.add_child(_picker)
	_label(content,"TUNE AUTHORED RECIPE  /  Draft only",16)
	var grid:=GridContainer.new();grid.columns=2;content.add_child(grid)
	for field: String in Tuning.FIELDS:
		_label(grid,LABELS[field],16)
		var input:=SpinBox.new();input.min_value=Tuning.FIELDS[field][0];input.max_value=Tuning.FIELDS[field][1]
		input.step=0.01;input.custom_minimum_size.x=114;input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		input.value_changed.connect(_edit.bind(field));_fields[field]=input;grid.add_child(input)
	var controls:=HBoxContainer.new();content.add_child(controls)
	_undo=_button(controls,"Undo",_undo_edit)
	_button(controls,"Revert pitch",_revert_pitch)
	_left=CheckButton.new();_left.text="Left-handed";_left.button_pressed=_player_left;_left.toggled.connect(func(_value: bool)->void:_clear_comparison())
	controls.add_child(_left)
	var context:=HBoxContainer.new();content.add_child(context)
	_label(context,"Mastery / "+Tuning.Style.STYLE_NAMES[_player_style],16)
	_mastery=SpinBox.new();_mastery.min_value=1;_mastery.max_value=SeasonDevelopment.PITCH_CAP;_mastery.step=1
	_mastery.value_changed.connect(func(_value: float)->void:_clear_comparison());context.add_child(_mastery)
	_compare=_button(content,"Compare real flight",_compare_flight);ClubhouseTheme.primary(_compare)
	_test_field=_button(content,"Test pitch on field  /  "+_player_name,_open_field)
	_comparison=_label(content,"Select Compare to run the shared flight solver.",14)
	_chart=TraceChart.new();_chart.custom_minimum_size=Vector2(260,156);content.add_child(_chart)
	var revision_row:=HBoxContainer.new();layout.add_child(revision_row)
	var save:=_button(revision_row,"Save revision",_save);ClubhouseTheme.primary(save)
	_revisions=OptionButton.new();_revisions.fit_to_longest_item=false
	_revisions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;revision_row.add_child(_revisions)
	_button(revision_row,"Open revision",_open_saved)
	_notice=_label(layout,"",14)
	_return_dialog=ConfirmationDialog.new()
	_return_dialog.title="Unsaved pitch draft"
	_return_dialog.dialog_text="Save this pitch draft before returning to the roster?"
	_return_dialog.ok_button_text="Save & return"
	_return_dialog.cancel_button_text="Cancel"
	_return_dialog.add_button("Discard & return",false,&"discard")
	_return_dialog.confirmed.connect(_save_and_return)
	_return_dialog.custom_action.connect(func(action: StringName)->void:
		if action==&"discard" and _return_dialog.visible:return_requested.emit())
	_return_dialog.about_to_popup.connect(func()->void:_return_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_return_dialog)

func _dirty()->bool:
	return not document.is_empty() and Tuning.encode(document)!=_saved

func _message(value: String)->void:
	_notice.text=value

func _refresh_status()->void:
	_status.text="PITCH DRAFT / %s / Career unchanged"%("UNSAVED" if _dirty() else "SAVED OR BASELINE")
	_status.add_theme_color_override("font_color",ClubhouseTheme.GOLD if _dirty() else ClubhouseTheme.PAPER)
	_undo.disabled=_history.is_empty()

func _refresh_picker()->void:
	_updating=true
	_picker.clear()
	var ids: Array=_rows.keys()
	ids.sort()
	var index:=0
	for id: String in ids:
		_picker.add_item(_rows[id].name+(" *" if document.get("changes",{}).has(id) else ""))
		_picker.set_item_metadata(_picker.item_count-1,id)
		if id==selected_id:index=_picker.item_count-1
	_picker.disabled=ids.is_empty()
	if not ids.is_empty():
		_picker.select(index);selected_id=str(_picker.get_item_metadata(index))
	_refresh_fields()
	_updating=false

func _choose(index: int)->void:
	if _updating:return
	selected_id=str(_picker.get_item_metadata(index))
	_refresh_fields();_clear_comparison()

func _refresh_fields()->void:
	var previous:=_updating;_updating=true
	var valid: bool=Roster.studio_storage_admitted() and not document.is_empty() and _rows.has(selected_id)
	for field: String in _fields:
		var spin: SpinBox=_fields[field];spin.editable=valid
		if valid:
			var base: float=_rows[selected_id].values[field]
			spin.set_value_no_signal(document.changes.get(selected_id,{}).get(field,base))
			spin.tooltip_text="Authored: %s"%str(base)
	_compare.disabled=not valid
	_test_field.disabled=not valid or _player_name.is_empty()
	_updating=previous
	_refresh_status()

func _apply(candidate: Dictionary)->void:
	if candidate.is_empty() or candidate==document:return
	_history.append(document.duplicate(true))
	if _history.size()>100:_history.pop_front()
	document=candidate;_refresh_picker();_clear_comparison()

func _edit(value: float,field: String)->void:
	if _updating or selected_id.is_empty():return
	_apply(Tuning.set_value(document,selected_id,field,value))

func _undo_edit()->void:
	if _history.is_empty():return
	document=_history.pop_back();_refresh_picker();_clear_comparison()

func _revert_pitch()->void:
	var candidate:=document.duplicate(true)
	if candidate.is_empty():return
	candidate.changes.erase(selected_id);_apply(Tuning.validate(candidate))

func _clear_comparison()->void:
	_chart.show_traces([],[])
	_comparison.text="Draft or selection changed. Compare to refresh the real flight."

func _compare_flight()->void:
	var original:=Tuning.styled_flight(Tuning.new_document(),selected_id,int(_mastery.value),_player_style,_left.button_pressed)
	var edited:=Tuning.styled_flight(document,selected_id,int(_mastery.value),_player_style,_left.button_pressed)
	if original.is_empty() or edited.is_empty():
		_clear_comparison();_comparison.text="The solver did not cross the plate for this draft. Review the tuning.";return
	_chart.show_traces(original.points,edited.points)
	_comparison.text="GRAY authored %.3fs, %.1fm/s at plate  |  GOLD draft %.3fs, %.1fm/s at plate\nSame player style and practice mastery; fixed center aim and seed 41. Command and stamina tune match behavior, not this chart."%[original.seconds,original.speed_mps,edited.seconds,edited.speed_mps]

func _refresh_revisions()->void:
	_revisions.clear();_revisions.add_item("Choose pitch revision")
	for id: String in Tuning.revisions():
		var saved:=Tuning.open_revision(id)
		_revisions.add_item("%d tuned / %s"%[saved.changes.size(),id.substr(0,8)])
		_revisions.set_item_metadata(_revisions.item_count-1,id)

func _save()->void:
	_save_revision()

func _save_revision()->bool:
	var path:=Tuning.save_revision(document)
	if path.is_empty():_message("Save refused; the draft is retained.");return false
	_saved=Tuning.encode(document);_refresh_revisions();_refresh_status()
	_message("Saved pitch revision "+path.get_file().get_basename().substr(0,12));return true

func _open_saved()->void:
	if _revisions.selected<=0:return
	var candidate:=Tuning.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():_message("Revision missing, stale or invalid.");return
	_apply(candidate);_saved=Tuning.encode(document);_refresh_status()
	_message("Opened pitch revision. Undo restores the previous draft.")

func _open_field()->void:
	if is_instance_valid(_lab) or _test_field.disabled:return
	var state:=Tuning.preview_exhibition(document,roster_draft,player_id,selected_id,int(_mastery.value),_left.button_pressed)
	if state==null:_message("Could not create isolated field practice. Draft unchanged.");return
	_shell.hide()
	_lab=PitchBatLab.new()
	_lab._configured_match=state;_lab._player_home=true;_lab._managed_match=true
	_lab.menu_exit_requested.connect(_close_field)
	_lab.match_return_requested.connect(_close_field)
	add_child(_lab)
	if _lab._match_state!=state:
		_close_field();_message("Field practice could not start.");return
	var overlay:=CanvasLayer.new();overlay.layer=20;_lab.add_child(overlay)
	var back:=Button.new();back.text="Return to Pitch Lab";back.position=Vector2(12,12);back.theme=theme
	back.pressed.connect(_close_field);overlay.add_child(back)

func _close_field()->void:
	if not is_instance_valid(_lab):return
	remove_child(_lab);_lab.queue_free();_lab=null
	_shell.show();_message("Returned from practice. Pitch and roster drafts retained.")

func request_return()->void:
	if is_instance_valid(_lab):_close_field();return
	if _return_dialog.visible:return
	if _dirty():_return_dialog.popup_centered(Vector2i(470,195))
	else:return_requested.emit()

func _save_and_return()->void:
	if _save_revision():return_requested.emit()
	else:_return_dialog.popup_centered.call_deferred(Vector2i(470,195))
