extends Node
## Controlled actual Forward menu and ordinary draft/active model only.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")

class HubApp extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd":
	var observed: Array[String]=[]
	func starter_player() -> bool: return true
	func lineup_allowed() -> bool: return true
	func play_next() -> void: observed.append("play")
	func resume_round() -> void: observed.append("resume")

var failures:=0
func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("CAREER_ACTION_FAIL ",label)
func _ready() -> void:call_deferred("exercise")
func exercise() -> void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay identity")
	var owner: RefCounted=Store.Owner.create_ordinary(7741,"standard")
	if owner==null: need(false,"detached starter");get_tree().quit(1);return
	for index in range(4):
		if not owner.session.choose_player(owner.session.offers()[0]): need(false,"detached pick");get_tree().quit(1);return
	var app:=HubApp.new()
	app.career_owner=owner;app.season=owner.session
	var menu:=Menu.new();app.menu=menu
	var root:=Control.new();add_child(root);root.size=Vector2(1280,720);root.add_child(menu);menu.build(app)
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		root.size=size;await get_tree().process_frame
		menu.render();await get_tree().process_frame;await get_tree().process_frame
		var panel: Control=menu.find_child("CareerNextAction",true,false)
		need(panel!=null and panel.get_index()==0,"actual active entry moves above details")
		if panel==null:continue
		var play: Button=null
		for node: Node in panel.find_children("*","Button",true,false):
			if node.text=="PLAY NEXT GAME":play=node
		need(play!=null and play.get_global_rect().end.y<=size.y+1,"next game visible")
		need(play!=null and play.icon!=null and play.get_meta("clubhouse_glyph","")=="play","labelled play glyph")
		for node: Node in panel.find_children("*","Button",true,false):
			if node.text=="LINEUP & DEFENSE":need(node.icon!=null and node.get_meta("clubhouse_glyph","")=="lineup","labelled lineup diamond")
			if node.text=="SHOP":need(node.icon!=null and node.get_meta("clubhouse_glyph","")=="shop","labelled shop bag")
		if play!=null:
			var count:=app.observed.size()
			play.pressed.emit()
			need(app.observed.size()==count+1 and app.observed.back()=="play","same live callback")
			menu.render()
			play.pressed.emit()
			need(app.observed.size()==count+1,"stale prior render callback refused")
			await get_tree().process_frame
	# Independent controlled held-score display. A fake score in a detached UI
	# fixture is not a real game, entitlement, or paid evidence.
	var fixture: Dictionary=app.season.pending_fixture()
	var pending: Array=[fixture.id,6,7]
	pending.resize(13)
	app.season.physical.pending={"human":pending,"reports":[]}
	menu.render();await get_tree().process_frame;await get_tree().process_frame
	var panel: Control=menu.find_child("CareerNextAction",true,false)
	need(panel!=null,"held result action at top")
	if panel!=null:
		var texts: Array[String]=[]
		var scores: Dictionary={}
		for node: Node in panel.find_children("*","Label",true,false):
			texts.append(node.text)
			if node.has_meta("score_side"):scores[node.get_meta("score_side")]=node.text
		need("PAYOUT PENDING" in " ".join(texts) and scores=={"away":"6","home":"7"},"named held score, no payout claim")
		need("SEASON CASH  /  0" in " ".join(texts),"actual current Cash not inferred payout")
		var resume: Button=null
		for node: Node in panel.find_children("*","Button",true,false):
			if node.text=="RESUME SAVED ROUND":resume=node
		need(resume!=null and resume.get_global_rect().end.y<=root.size.y+1,"held action stays visible at compact size")
		need(resume!=null and resume.icon!=null and resume.get_meta("clubhouse_glyph","")=="resume","labelled resume glyph")
		if resume!=null:resume.pressed.emit();need(app.observed.back()=="resume","same resume callback")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed save touched")
	root.queue_free();await get_tree().process_frame;app.free()
	print("CAREER_ACTION_CONTROLLED failures=",failures," visual_render=false installed_writer=false")
	get_tree().quit(0 if failures==0 else 1)
