extends Node
## Actual Forward model and menu. Detached callback witness, no owner saving.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")

class LineupApp extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd":
	var observed: Array=[]
	var ticket: RefCounted
	func starter_player() -> bool: return true
	func lineup_ticket() -> RefCounted:
		ticket=RefCounted.new()
		return ticket
	func lineup_swap(first: int,second: int,value: RefCounted) -> void:
		if value==ticket: observed.append(["swap",first,second])
	func lineup_starter(index: int,value: RefCounted) -> void:
		if value==ticket: observed.append(["starter",index])
	func lineup_fielder(index: int,value: RefCounted) -> void:
		if value==ticket: observed.append(["fielder",index])
	func lineup_play(value: RefCounted) -> void:
		if value==ticket: observed.append(["play"])

var failures:=0
func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("LINEUP_CARDS_FAIL ",label)

func _ready() -> void: call_deferred("exercise")
func exercise() -> void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","gameplay identity")
	var owner: RefCounted=Store.Owner.create_ordinary(7741,"standard")
	need(owner!=null,"actual detached starter")
	if owner==null: get_tree().quit(1);return
	for index in range(4):
		if not owner.session.choose_player(owner.session.offers()[0]):
			need(false,"legal detached draft")
			get_tree().quit(1);return
	var app:=LineupApp.new()
	app.career_owner=owner;app.season=owner.session
	var roster: Array=app.season.teams[0].roster.duplicate()
	need(roster.size()==4,"actual four-player roster")
	var menu:=Menu.new()
	app.menu=menu
	var root:=Control.new()
	add_child(root)
	root.size=Vector2(1280,720)
	root.add_child(menu)
	menu.build(app)
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		get_tree().root.size=Vector2i(size)
		root.size=size
		await get_tree().process_frame
		menu.show_lineup()
		await get_tree().process_frame
		await get_tree().process_frame
		var grid: GridContainer=menu.find_child("LineupCards",true,false)
		need(grid!=null and grid.get_child_count()==4,"four cards")
		if grid==null: continue
		print("LINEUP_LAYOUT window=",get_tree().root.size," grid=",grid.size," rect=",grid.get_global_rect()," columns=",grid.columns)
		need(grid.columns==(4 if size.x>=1120 else 2) and grid.get_global_rect().end.x<=size.x+1,"compact and normal card geometry")
		var chosen: Array[String]=[]
		for index in range(4):
			var card: Node=grid.get_child(index)
			var player: PlayerDefinition=app.season.player_definition(roster[index])
			chosen.append(card.get_meta("lineup_id"))
			var found_inspection:=false
			for child: Node in card.find_children("*","Button",true,false):
				if child.get_meta("inspect_player","")==String(player.id):
					found_inspection=true
					need(child.get_meta("scouting_name",false),"actual labelled player credential banner")
				if child.get_meta("lineup_action","")!="swap":continue
				var indices: Array=child.get_meta("lineup_indices")
				need(indices[0]==index and child.disabled==(indices[1]<0 or indices[1]>=4),"swap indices and boundary")
			need(found_inspection,"real player inspector retained")
			var stats: Control=card.find_child("LineupRatings",true,false)
			need(stats!=null and stats.get_child_count()==4,"actual four match ratings")
			var labels:=SeasonPlayerCard.rating_names(player);var values:=SeasonPlayerCard.values(player)
			for k in range(4):
				var row: Node=stats.get_child(k)
				need(row.get_meta("rating_name")==labels[k] and row.get_meta("rating")==values[k],"exact effective match values")
				var bar: ProgressBar=row.find_child("ScoutingGrade",true,false)
				need(bar!=null and bar.max_value==10 and int(bar.value)==values[k],"grade strip exact actual match rating")
				var name: Label=row.get_child(0)
				need(name.autowrap_mode==TextServer.AUTOWRAP_OFF and name.size.x+0.1>=name.get_minimum_size().x,"full unwrapped rating label")
			var pitch_ids: Array[String]=[]
			for pitch: PitchDefinition in player.starting_pitches:pitch_ids.append(String(pitch.id))
			var found_pitch:=false
			for label: Node in card.find_children("*","Label",true,false):
				if label.has_meta("pitch_ids"):found_pitch=label.get_meta("pitch_ids")==pitch_ids
			need(found_pitch,"actual pitch IDs")
		need(chosen==roster,"batting order exact")
		var pitcher: OptionButton=null
		var fielder: OptionButton=null
		var down: Button=null
		var play: Button=null
		for node: Node in menu.find_children("*","BaseButton",true,false):
			if node.get_meta("lineup_action","")=="starter":pitcher=node
			if node.get_meta("lineup_action","")=="fielder":fielder=node
			if node.get_meta("lineup_indices",[])==[0,1]:down=node
			if node.get_meta("lineup_action","")=="play":play=node
		need(pitcher!=null and fielder!=null and pitcher.selected==app.season.starter_index
			and fielder.selected==app.season.fielder_index and fielder.is_item_disabled(app.season.starter_index),"distinct real defense choices")
		need(play!=null and play.get_global_rect().end.y<=size.y+1,"footer Play remains visible")
		if size.x>=1120 and pitcher!=null and fielder!=null:
			var scroll: ScrollContainer=menu._body.get_parent()
			var viewport_rect:=scroll.get_global_rect()
			need(viewport_rect.encloses(grid.get_global_rect()),"all batting cards visible at normal size")
			need(viewport_rect.encloses(pitcher.get_global_rect()) and viewport_rect.encloses(fielder.get_global_rect()),"both assignments visible at normal size")
		if down!=null:
			down.grab_focus()
			need(down.has_focus(),"swap focus visible path")
			down.pressed.emit()
			need(app.observed.back()==["swap",0,1],"actual ticketed swap callback")
			menu.show_lineup()
			var before:=app.observed.size()
			down.pressed.emit()
			need(app.observed.size()==before,"stale render swap refused")
			await get_tree().process_frame
		# Fresh controls after the guard test, preserve native option ticket.
		for node: Node in menu.find_children("*","BaseButton",true,false):
			if node.get_meta("lineup_action","")=="starter":pitcher=node
			if node.get_meta("lineup_action","")=="fielder":fielder=node
			if node.get_meta("lineup_action","")=="play":play=node
		pitcher.item_selected.emit(2)
		need(app.observed.back()==["starter",2],"pitcher callback exact index")
		fielder.item_selected.emit(3)
		need(app.observed.back()==["fielder",3],"fielder callback exact index")
		play.pressed.emit()
		need(app.observed.back()==["play"],"play callback exact ticket")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH) and app.season.teams[0].roster==roster,"detached read-only callback proof")
	root.queue_free();await get_tree().process_frame
	app.free()
	print("LINEUP_CARDS_CONTROLLED failures=",failures," visual_render=false installed_writer=false")
	get_tree().quit(0 if failures==0 else 1)
