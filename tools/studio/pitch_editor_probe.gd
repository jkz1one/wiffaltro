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
	lab._mastery.value=5
	lab._left.button_pressed=true
	lab._compare.pressed.emit();await get_tree().process_frame
	need(lab._chart.original.size()>1 and lab._chart.edited.size()>1 and lab._chart.original!=lab._chart.edited and "GOLD draft" in lab._comparison.text,"actual solver chart data")
	var encoded:=Tuning.encode(lab.document)
	var styled:=Tuning.materialized_recipe(lab.document,id,5,lab._player_style)
	var untouched:=Tuning.Style.materialize(id,5,lab._player_style)
	var base:=Tuning.preview_recipe(Tuning.new_document(),id)
	need(styled!=null and is_equal_approx(styled.nominal_velocity_mps,(speed+2)*untouched.nominal_velocity_mps/base.nominal_velocity_mps) and styled.mastery_level==5,"exact mastered style pace projection")
	lab._test_field.pressed.emit()
	await get_tree().process_frame
	await get_tree().physics_frame
	var field: PitchBatLab=lab._lab
	need(is_instance_valid(field) and not lab._shell.visible,"actual pitch practice launched")
	if is_instance_valid(field):
		var selected: PlayerDefinition=field._match_state.home_team.current_pitcher().definition
		need(String(selected.id)==editor.selected_id and selected.starting_pitches.size()==1 and String(selected.starting_pitches[0].id)==id and selected.starting_pitches[0].mastery_level==5 and selected.throws==PlayerDefinition.Handedness.LEFT and is_equal_approx(selected.starting_pitches[0].nominal_velocity_mps,styled.nominal_velocity_mps),"practice uses actual tuned pitch, style, mastery and selected hand")
		var advance:=InputEventAction.new();advance.action=&"match_advance";advance.pressed=true
		if field._match_presentation_director.blocks_gameplay():field._unhandled_input(advance)
		await get_tree().process_frame
		var press:=InputEventAction.new();press.action=&"pitch_release";press.pressed=true
		field._unhandled_input(press)
		need(field._release_controller.active,"normal practice windup")
		await get_tree().create_timer(0.18).timeout
		var release:=InputEventAction.new();release.action=&"pitch_release";release.pressed=false
		field._unhandled_input(release)
		need(field._throw_number>0 and field._pitch_actor.running and String(field._pitch_actor.parameters.pitch_id)==id,"actual draft pitch flight actor launches")
		lab.request_return();await get_tree().process_frame
		need(lab._lab==null and lab._shell.visible and Tuning.encode(lab.document)==encoded,"field return retains draft")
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
