extends Node
const Editor=preload("res://studio/roster_editor.tscn")
const Roster=preload("res://studio/roster_document.gd")
const Economy=preload("res://studio/economy_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("ECONOMY_EDITOR_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var editor=Editor.instantiate();add_child(editor);await get_tree().process_frame
	var original:=Roster.encode(editor.document)
	need(editor._shell.get_combined_minimum_size().x<=700 and editor._shell.get_combined_minimum_size().y<=400,"compact main navigation fits")
	editor._open_economy_editor();await get_tree().process_frame
	var ui: Variant=editor._economy_editor
	if ui==null:get_tree().quit(1);return
	need(ui._items.item_count==60 and not editor._shell.visible,"all actual catalog entries")
	need(ui._shell.get_combined_minimum_size().x<=700 and ui._shell.get_combined_minimum_size().y<=400,"compact controls fit")
	ui._category.select(1);ui._category.item_selected.emit(1)
	ui._search.text="Wide Barrel";ui._search.text_changed.emit("Wide Barrel")
	need(ui.selected_id=="BAT-CON-01" and ui._items.item_count==1 and ui._price.value==10,"actual gear filter and authored price")
	ui._price.value=11
	need(ui._dirty() and ui.document.changes["BAT-CON-01"]==11,"real edit control")
	ui._trial.pressed.emit()
	need("AUTHORED / Price 10" in ui._trial_output.text and "DRAFT / Price 11" in ui._trial_output.text and "18 → 7" in ui._trial_output.text and "Resale 5" in ui._trial_output.text,"actual ledger quote displayed")
	ui._category.select(2);ui._category.item_selected.emit(2)
	ui._search.text="Take Your Base";ui._search.text_changed.emit("Take Your Base")
	need(ui.selected_id=="D01" and ui._price.value==8 and not "AUTHORED / Price 10" in ui._trial_output.text,"actual sponsor filter clears stale quote")
	ui._price.value=20;ui._trial.pressed.emit()
	need("Refused" in ui._trial_output.text,"real insufficient Cash refusal")
	var proposed:=Economy.encode(ui.document)
	editor.notification(NOTIFICATION_WM_CLOSE_REQUEST);await get_tree().process_frame
	need(ui._return_dialog.visible,"main close refuses losing dirty price draft")
	ui._return_dialog.get_cancel_button().pressed.emit();await get_tree().process_frame
	need(Economy.encode(ui.document)==proposed and not ui._return_dialog.visible,"cancel retained")
	ui._save();need(not ui._dirty() and ui._revisions.item_count==2,"saved revision browser")
	ui._revert();ui._revisions.select(1);ui._open_saved()
	need(Economy.encode(ui.document)==proposed,"reopened exact price proposal")
	ui.request_return();await get_tree().process_frame
	need(editor._economy_editor==null and editor._shell.visible and Roster.encode(editor.document)==original,"return preserves roster")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
	print("ECONOMY_EDITOR_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
