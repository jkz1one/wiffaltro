extends Node
const Editor=preload("res://studio/roster_editor.tscn")
const Venue=preload("res://studio/venue_document.gd")
const Roster=preload("res://studio/roster_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("VENUE_EDITOR_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var editor=Editor.instantiate();add_child(editor);await get_tree().process_frame
	var roster_before:=Roster.encode(editor.document)
	editor._module_picker.select(4);editor._module_picker.item_selected.emit(4);await get_tree().process_frame
	var ui: Variant=editor._venue_editor
	if ui==null:get_tree().quit(1);return
	need(ui._shell.get_combined_minimum_size().x<=700 and ui._shell.get_combined_minimum_size().y<=400,"compact venue page")
	need(ui._cone.disabled and ui._chair.disabled and "4 / 4" in ui._summary.text,"fixed car and actual capacity")
	var before_quote:=Venue.encode(ui.document)
	ui._asset_toggle.pressed.emit()
	need(ui._asset_panel.visible and ui._asset_picker.item_count==112,"all actual construction register entries visible through browse")
	ui._asset_search.text="ST-037";ui._asset_search.text_changed.emit("ST-037")
	need(ui._asset_picker.item_count==1 and ui._asset_id=="ST-037" and "Quote refused" in ui._asset_details.text,"locked native quantity quote reflected")
	ui._asset_quantity.value=4
	ui._asset_trial.button_pressed=true
	need("Quote: 560 Credits" in ui._asset_details.text and "260 Credits" in ui._asset_details.text,"real first and repeat lights quote reflected")
	ui._asset_search.text="ST-090";ui._asset_search.text_changed.emit("ST-090")
	ui._asset_quantity.value=2
	need("Quote: 860 Credits" in ui._asset_details.text and "320 Credits" in ui._asset_details.text,"electronic scoreboard authority reflected")
	ui._asset_search.text="nonexistent";ui._asset_search.text_changed.emit("nonexistent")
	need(ui._asset_picker.disabled and "No matching" in ui._asset_details.text,"empty search handled")
	ui._asset_toggle.pressed.emit()
	need(not ui._asset_panel.visible and Venue.encode(ui.document)==before_quote and not ui._dirty(),"quote search and toggle never modify yard draft")
	ui._cleared.button_pressed=true
	need(not ui._cone.disabled and not ui._chair.disabled,"explicit cleared practice enables props")
	ui._receiver.button_pressed=true
	ui._cone.select(1);ui._cone.item_selected.emit(1)
	ui._chair.select(3);ui._chair.item_selected.emit(3)
	ui._yaw.select(1);ui._yaw.item_selected.emit(1)
	need(ui.document.receiver and ui.document.cone_site=="O-L1" and ui.document.chair_site=="O-R1" and ui.document.chair_yaw==90,"actual controls produce validated placements")
	var draft:=Venue.encode(ui.document)
	ui._chair.select(1);ui._chair.item_selected.emit(1)
	need(Venue.encode(ui.document)==draft and ui._notice.text.contains("Layout refused"),"duplicate site refuses and retains draft")
	ui._test.pressed.emit();await get_tree().process_frame;await get_tree().physics_frame
	var lab: PitchBatLab=ui._lab
	need(is_instance_valid(lab) and lab.has_meta("stadium_property"),"actual live venue mounted")
	if is_instance_valid(lab):
		var property: StadiumPropertyGeometry=lab.get_meta("stadium_property")
		need(property.objects.has("starter-v1:ST-001") and property.objects.has("starter-v1:ST-003") and property.objects.has("starter-v1:ST-079"),"exact three real placements")
		PitchBatLabFeelSupport.skip_match_presentation(lab)
		var press:=InputEventAction.new();press.action=&"pitch_release";press.pressed=true;lab._unhandled_input(press)
		await get_tree().create_timer(0.18).timeout
		var release:=InputEventAction.new();release.action=&"pitch_release";release.pressed=false;lab._unhandled_input(release)
		need(lab._pitch_actor.running,"actual field pitch")
		ui.request_return();await get_tree().process_frame
		need(ui._lab==null and Venue.encode(ui.document)==draft,"field return exact draft")
	ui._save();need(not ui._dirty() and ui._revisions.item_count==2,"saved yard revision browser")
	ui._reset();ui._revisions.select(1);ui._open_saved()
	need(Venue.encode(ui.document)==draft,"exact saved yard reopened")
	ui.request_return();await get_tree().process_frame
	need(editor._venue_editor==null and editor._module_picker.selected==0 and Roster.encode(editor.document)==roster_before,"module return preserves roster")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
	print("VENUE_EDITOR_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
