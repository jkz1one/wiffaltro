extends Node
# Controlled real close-dialog presentation. No earned entitlement or write.
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")

func _ready()->void:
	call_deferred("exercise")

func need(ok:bool,message:String)->bool:
	if not ok:
		printerr("CAREER_CLOSE_COPY_FAIL ",message)
		get_tree().quit(1)
	return ok

func exercise()->void:
	if not need(OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak"),"isolated empty slots"):return
	var app:=App.new()
	add_child(app)
	await get_tree().process_frame
	var revision:PackedByteArray="synthetic-close-copy".to_utf8_buffer()
	var view:Dictionary={"bytes":revision,"state":"dynasty_regular_done","ordinal":2,"picks":[],
		"round":10,"postseason":"semifinal_exit","dynasty_closed":false,"close_available":true,
		"credits":410,"cash":134,"completion":{"total":74}}
	app._open_installed_dugout_d1(view)
	app.show_season()
	await get_tree().process_frame
	app.request_installed_dugout_d1_close("stale-copy".to_utf8_buffer())
	if not need(app._lifecycle_action.is_empty(),"stale review rejected"):return
	app.request_installed_dugout_d1_close(revision)
	await get_tree().process_frame
	var dialog:ConfirmationDialog=app._lifecycle_dialog
	if not need(dialog.visible and dialog.title=="Close Dynasty Season 2?" and dialog.dialog_text.contains("one-time Club Credits reward") and dialog.dialog_text.contains("results and Season Cash stay saved"),"plain actual close review preserves reward and results"):return
	dialog.canceled.emit()
	await get_tree().process_frame
	if not need(app._lifecycle_action.is_empty() and not dialog.visible and app.saved_bytes==revision and not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak"),"Cancel preserves detached state; no save"):return
	app.queue_free()
	await get_tree().process_frame
	print("CAREER_CLOSE_COPY_PASS actual_dialog=true stale_refused=true cancel_unchanged=true installed_write=false")
	get_tree().quit()
