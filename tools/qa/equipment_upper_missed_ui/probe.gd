extends Node
## Detached presentation fixture. No Career created; Store must refuse it.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
class ViewApp extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd":
	var observed: Array[String]=[]
	func starter_player()->bool:return true
	func play_installed_dugout_d1_cpu(expected:PackedByteArray)->void:
		if _installed_dugout_d1_round_menu(expected): observed.append("cpu")
	func request_installed_dugout_d1_close(expected:PackedByteArray)->void:
		if expected==saved_bytes: observed.append("close")
	func cancel_installed_dugout_d1_cpu()->void:
		if installed_dugout_d1_cpu_running(): observed.append("cancel")
var checks:=0
var failures:=0
func need(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("EQUIPMENT_MISSED_UI_FAIL ",label)
func find_button(menu:Node,text:String)->Button:
	for node:Node in menu.find_children("*","Button",true,false):
		if node.text==text and node.visible:return node
	return null
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay signature")
	var app:=ViewApp.new()
	app.saved_bytes=PackedByteArray([2,4,6])
	var menu:=Menu.new();app.menu=menu
	var root:=Control.new();add_child(root);root.size=Vector2(1000,650);root.add_child(menu);menu.build(app)
	for size: Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		for count:int in 4:
			var scores:Array=[]
			for i:int in count:scores.append([i+3,i+5])
			app.installed_dugout_d1_draft={"state":"equipment_d4_cpu_playoffs","bytes":app.saved_bytes.duplicate(),"credits":1200,"cash":80,"missed_playoff_scores":scores,"missed_playoff_available":count<3,"close_available":count==3}
			menu.render();await get_tree().process_frame
			var action:String="CLOSE EQUIPMENT D4 SEASON" if count==3 else ("PLAY FINAL" if count==2 else "PLAY SEMIFINAL %d"%(count+1))
			var button:=find_button(menu,action)
			need(button!=null,"correct distinct next action %s"%action)
			need(find_button(menu,"SETTLE EQUIPMENT D4 REGULAR") == null,"no extra payout/settle button")
			need(find_button(menu,"PLAY EQUIPMENT D4 SEMIFINAL")==null,"no managed semifinal")
			if button!=null:
				var previous:=app.observed.size();button.pressed.emit()
				need(app.observed.size()==previous+1 and app.observed.back()==("close" if count==3 else "cpu"),"correct bound callback")
		app.installed_dugout_d1_draft.missed_playoff_available=true
		app.installed_dugout_d1_draft.close_available=false
		app.ai_runner=Node.new()
		menu.render();await get_tree().process_frame
		var cancel:=find_button(menu,"CANCEL CPU GAME")
		need(cancel!=null and find_button(menu,"PLAY FINAL")==null,"busy cancel only")
		if cancel!=null:cancel.pressed.emit();need(app.observed.back()=="cancel","actual cancel state")
		app.ai_runner.free();app.ai_runner=null
	need(not Store.start_installed_dugout_d1_cpu(app) and Store.complete_installed_equipment_d4_managed(app).is_empty(),"detached UI cannot write or launch native CPU")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed save")
	root.queue_free();await get_tree().process_frame;app.free()
	print("EQUIPMENT_MISSED_UI_CONTROLLED checks=",checks," failures=",failures," installed=false")
	get_tree().quit(0 if failures==0 else 1)
