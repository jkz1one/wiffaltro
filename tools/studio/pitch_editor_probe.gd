extends Node
const Roster=preload("res://studio/roster_document.gd")
const Tuning=preload("res://studio/pitch_document.gd")
const Editor=preload("res://studio/roster_editor.tscn")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("PITCH_EDITOR_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var editor=Editor.instantiate()
	add_child(editor);await get_tree().process_frame
	var roster_before:=Roster.encode(editor.document)
	editor._open_pitch_editor()
	await get_tree().process_frame
	var lab: Variant=editor._pitch_editor
	need(lab!=null and not editor._shell.visible and lab._picker.item_count==34,"real pitch creator entry and choices")
	if lab==null:get_tree().quit(1);return
	need(lab._shell.get_combined_minimum_size().x<=700 and lab._shell.get_combined_minimum_size().y<=400,"compact pitch controls")
	var id: String=lab.selected_id
	var speed: float=lab._fields.nominal_velocity_mps.value
	lab._fields.nominal_velocity_mps.value=speed+2
	need(lab._dirty() and lab.document.changes[id].nominal_velocity_mps==speed+2,"real spinbox draft update")
	lab._compare.pressed.emit();await get_tree().process_frame
	need(lab._chart.original.size()>1 and lab._chart.edited.size()>1 and lab._chart.original!=lab._chart.edited and "GOLD draft" in lab._comparison.text,"actual solver chart data")
	var encoded:=Tuning.encode(lab.document)
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	need(lab._return_dialog.visible and editor._pitch_editor==lab,"main close guards pitch draft")
	lab._return_dialog.get_cancel_button().pressed.emit();await get_tree().process_frame
	need(not lab._return_dialog.visible and Tuning.encode(lab.document)==encoded,"cancel keeps exact pitch draft")
	lab._save()
	need(not lab._dirty() and lab._revisions.item_count==2,"immutable revision browser")
	lab._revert_pitch();need(lab.document.changes.is_empty(),"revert exact authored pitch")
	lab._revisions.select(1);lab._open_saved()
	need(Tuning.encode(lab.document)==encoded and not lab._dirty(),"reload exact pitch revision")
	lab._undo_edit();need(lab.document.changes.is_empty() and lab._dirty(),"undo reopen retains prior draft")
	lab.request_return();await get_tree().process_frame
	need(lab._return_dialog.visible,"return guards dirty draft")
	lab._return_dialog.custom_action.emit(&"discard");await get_tree().process_frame
	need(editor._pitch_editor==null and editor._shell.visible and Roster.encode(editor.document)==roster_before,"return keeps exact separate roster")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no game save")
	print("PITCH_EDITOR_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
