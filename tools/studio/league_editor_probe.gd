extends Node
const Editor=preload("res://studio/roster_editor.tscn")
const Rules=preload("res://studio/league_document.gd")
const Roster=preload("res://studio/roster_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("LEAGUE_EDITOR_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var editor=Editor.instantiate();add_child(editor);await get_tree().process_frame
	var before:=Roster.encode(editor.document)
	editor._module_picker.select(5);editor._module_picker.item_selected.emit(5);await get_tree().process_frame
	var ui: Variant=editor._league_editor
	if ui==null:get_tree().quit(1);return
	need(ui._league.item_count==9 and ui._tier.item_count==5 and ui._rows.size()==45,"real league/tier choices")
	need(ui._shell.get_combined_minimum_size().x<=700 and ui._shell.get_combined_minimum_size().y<=400,"compact league controls")
	var idx: int=Rules.Unlocks.IDS.find("earnings")
	ui._league.select(idx);ui._league.item_selected.emit(idx)
	ui._tier.select(3);ui._tier.item_selected.emit(3)
	need(ui.selected_id=="earnings:3" and "Win a championship in Equipment" in ui._policy.text and "CURRENT BASE: 20" in ui._scenario.text,"actual prerequisite and margin rule")
	ui._win_delta.value=2;ui._loss_delta.value=-3
	need(ui._dirty() and "PROPOSED: 22" in ui._scenario.text,"real display of explicit draft-only reward")
	ui._own.value=0;ui._opponent.value=9
	need("CURRENT BASE: 10" in ui._scenario.text and "PROPOSED: 7" in ui._scenario.text,"bounded current loss and proposal")
	ui._own.value=9
	need("non-tied" in ui._scenario.text,"invalid tie does not produce reward")
	var proposal:=Rules.encode(ui.document)
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST);await get_tree().process_frame
	need(ui._return_dialog.visible,"dirty close guard")
	ui._return_dialog.get_cancel_button().pressed.emit();await get_tree().process_frame
	need(Rules.encode(ui.document)==proposal,"cancel exact proposal")
	ui._save();need(not ui._dirty() and ui._revisions.item_count==2,"saved league proposal")
	ui._revert();ui._revisions.select(1);ui._open_saved()
	need(Rules.encode(ui.document)==proposal and not ui._dirty(),"exact reopened rule proposal")
	ui.request_return();await get_tree().process_frame
	need(editor._league_editor==null and editor._module_picker.selected==0 and Roster.encode(editor.document)==before,"return preserves independent roster")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	print("LEAGUE_EDITOR_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
