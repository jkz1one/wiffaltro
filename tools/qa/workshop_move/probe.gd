extends Node
## Controlled actual shared-editor callbacks. No installed slot or earned career.
const UI=preload("res://src/presentation/stadium/shared_stadium_workshop_ui.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
const CONE="starter-v1:ST-001"
const LAWN="starter-v1:ST-003"
var checks:=0
var failures:=0
var app:SeasonApp
func need(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("WORKSHOP_MOVE_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func option(site:String)->OptionButton:
	for child:Node in app.menu._body.find_children("*","OptionButton",true,false):
		if child.get_meta("shared_stadium_site","")==site:return child
	return null
func index_for(site:String,copy:String)->int:
	var select:=option(site)
	if select==null:return -1
	if copy.is_empty():return 0
	for i:int in range(1,select.item_count):
		if select.get_item_text(i).contains(copy):return i
	return -1
func choose(site:String,copy:String)->void:
	var select:=option(site);var index:=index_for(site,copy)
	need(select!=null and index>=0 and not select.disabled,"available selector "+site+" "+copy)
	if select!=null and index>=0:select.item_selected.emit(index)
func selected(site:String,copy:String)->bool:
	var select:=option(site)
	return select!=null and index_for(site,copy)>=0 and select.selected==index_for(site,copy)
func yaw(site:String)->OptionButton:
	var select:=option(site)
	if select==null:return null
	var parent:=select.get_parent()
	if select.get_index()+1>=parent.get_child_count():return null
	var node:=parent.get_child(select.get_index()+1)
	return node as OptionButton if node is OptionButton and node.item_count==4 and node.get_item_text(0)=="Turn 0°" else null
func exercise()->void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay identity")
	app=SeasonApp.new()
	app.season=SeasonState.create(701,false,true,true)
	app.season.career=ClubCareer.new()
	need(app.season.career.start(app.season),"isolated ordinary synthetic ledger")
	app.season.phase=SeasonState.Phase.COMPLETE
	app.menu=SeasonMenu.new();app.menu.build(app);add_child(app.menu)
	var paid:=ClubPlayers.assets(app.season.career)
	var before:=paid.to_data()
	for layout in [StadiumStarterLayout.empty(),StadiumFieldStyles.upgrade(StadiumStarterLayout.empty())]:
		UI.show(app,layout,paid.revision())
		await get_tree().process_frame
		choose("O-L1",CONE);need(selected("O-L1",CONE),"starter cone placed")
		choose("O-R1",LAWN);need(selected("O-R1",LAWN),"lawn chair placed")
		var turn:=yaw("O-R1")
		need(turn!=null and not turn.disabled,"lawn rotation available")
		if turn!=null:turn.item_selected.emit(1)
		turn=yaw("O-R1");need(turn!=null and turn.selected==1,"lawn rotated 90 degrees")
		var old:=option("O-L1")
		var stale: Callable=old.item_selected.get_connections()[0].callable
		choose("O-L2",CONE)
		need(selected("O-L2",CONE) and selected("O-L1",""),"direct move clears old cone site")
		need(selected("O-R1",LAWN),"other obstacle preserved")
		choose("O-R2",LAWN)
		turn=yaw("O-R2");need(selected("O-R2",LAWN) and selected("O-R1","") and turn!=null and turn.selected==1,"direct chair move preserves orientation")
		choose("O-L2",LAWN)
		turn=yaw("O-L2");need(selected("O-L2",LAWN) and selected("O-R2","") and turn!=null and turn.selected==1,"move into occupied site stores cone, preserves chair angle")
		choose("O-R1",CONE);need(selected("O-R1",CONE),"displaced cone remains owned and placeable")
		var active_body:=app.menu._body
		stale.call(0)
		need(app.menu._body==active_body and selected("O-R1",CONE),"retired callback cannot change new preview")
		choose("O-L2","");need(selected("O-L2","") and selected("O-R1",CONE),"explicit storage still works")
		need(ClubCareer.same(before,ClubPlayers.assets(app.season.career).to_data()),"no purchase, mutation or save")
		await get_tree().process_frame
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	app.menu.queue_free();await get_tree().process_frame
	app.free();await get_tree().process_frame
	print("WORKSHOP_MOVE_CONTROLLED checks=",checks," failures=",failures," installed=false")
	get_tree().quit(0 if failures==0 else 1)
