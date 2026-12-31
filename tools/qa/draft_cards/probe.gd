extends Node
## Real Forward draft and actual successor menu tree. Callback witness stays
## detached; this probe does not simulate a native installed save owner.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")

class DraftApp extends App:
	var called: Array[String]=[]
	func starter_player() -> bool: return true
	func draft(id: String) -> void:
		called.append(id)

var failures:=0
func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("DRAFT_CARDS_FAIL ",label)

func _ready() -> void: call_deferred("exercise")

func exercise() -> void:
	var fingerprint: String=Catalog.signature()
	need(fingerprint=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","gameplay fingerprint unchanged")
	var owner: RefCounted=Store.Owner.create_ordinary(7741,"standard")
	need(owner!=null and owner.session.phase==SeasonState.Phase.DRAFT,"actual detached Forward starter")
	if owner==null:
		get_tree().quit(1)
		return
	var app:=DraftApp.new()
	app.career_owner=owner
	app.season=owner.session
	var offers: Array[String]=app.season.offers()
	need(not offers.is_empty(),"authored offers")
	var menu:=Menu.new()
	app.menu=menu
	var root:=Control.new()
	add_child(root)
	get_tree().root.size=Vector2i(1280,720)
	root.size=Vector2(1280,720)
	root.add_child(menu)
	menu.build(app)
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		root.size=size
		await get_tree().process_frame
		menu.render()
		await get_tree().process_frame
		await get_tree().process_frame
		var grid: GridContainer=menu.find_child("DraftOffers",true,false)
		var progress: Control=menu.find_child("DraftProgress",true,false)
		need(grid!=null and progress!=null and grid.get_child_count()==offers.size(),"all draft offers and progress")
		if grid==null: continue
		need(grid.columns==(3 if size.x>=1000 else 2),"responsive column count")
		need(grid.get_global_rect().end.x<=size.x+1,"no horizontal overflow")
		var seen: Array[String]=[]
		var first: Button=null
		for card: Node in grid.get_children():
			var id: String=card.get_meta("draft_id","")
			seen.append(id)
			var player: PlayerDefinition=app.season.build.definition(id)
			var buttons=card.find_children("*","Button",true,false)
			need(buttons.size()==1 and buttons[0].text==player.display_name and buttons[0].get_meta("draft_id")==id,"exact offer action")
			if first==null and buttons.size()==1: first=buttons[0]
			var ratings: Control=card.find_child("CareerRatings",true,false)
			var stats: Dictionary=app.season.build.player(id).get("stats",{})
			need(ratings!=null and ratings.get_child_count()==4,"four effective ratings")
			for row: Node in ratings.get_children():
				need(row.get_meta("rating")==stats[row.get_meta("stat")],"exact authored effective rating")
				var bar: ProgressBar=row.find_child("ScoutingGrade",true,false)
				need(bar!=null and bar.max_value==10 and int(bar.value)==int(row.get_meta("rating")),"grade strip exact authored effective rating")
				var name: Label=row.get_child(0)
				need(name.autowrap_mode==TextServer.AUTOWRAP_OFF and name.size.x+0.1>=name.get_minimum_size().x,"full unwrapped rating label")
			need(buttons.size()==1 and buttons[0].get_meta("scouting_name",false),"actual labelled player credential banner")
			var pitch_ids: Array[String]=[]
			for pitch: PitchDefinition in player.starting_pitches: pitch_ids.append(String(pitch.id))
			var found:=false
			for label: Node in card.find_children("*","Label",true,false):
				if label.has_meta("pitch_ids"): found=label.get_meta("pitch_ids")==pitch_ids
			need(found,"exact actual repertoire ids")
		need(seen==offers,"offer order unchanged")
		if first!=null:
			first.grab_focus()
			need(first.has_focus(),"keyboard focus can enter card")
			var received:=app.called.size()
			first.pressed.emit()
			need(app.called.size()==received+1 and app.called.back()==offers[0],"actual bound callback has correct ID")
			menu.render()
			first.pressed.emit()
			need(app.called.size()==received+1,"stale render callback refused")
			await get_tree().process_frame
	# Keep the full logical canvas while reducing the actual Window size,
	# as the shipped canvas_items stretch does on the Mac.
	root.size=Vector2(1280,720)
	get_tree().root.size=Vector2i(1280,720)
	menu.render();await get_tree().process_frame;await get_tree().process_frame
	var responsive: GridContainer=menu.find_child("DraftOffers",true,false)
	need(responsive!=null and responsive.columns==3,"full physical width")
	get_tree().root.size=Vector2i(700,400)
	await get_tree().process_frame;await get_tree().process_frame
	need(responsive!=null and responsive.columns==2,"compact physical window uses two columns even on full logical canvas")
	print("DRAFT_PHYSICAL_WIDTH window=",get_tree().root.size," grid_width=",responsive.size.x," columns=",responsive.columns)
	get_tree().root.size=Vector2i(1280,720)
	root.size=Vector2(700,400)
	await get_tree().process_frame
	need(app.season.picks.is_empty(),"bound callback witness does not mutate a save")
	var chosen_name: String=app.season.build.definition(offers[0]).display_name
	need(app.season.choose_player(offers[0]),"actual detached model pick")
	menu.render()
	await get_tree().process_frame
	var picked: Control=menu.find_child("DraftProgress",true,false)
	var grid: Control=menu.find_child("DraftOffers",true,false)
	var picked_text: Array[String]=[]
	for label: Node in picked.find_children("*","Label",true,false): picked_text.append(label.text)
	need("1 OF 4 SELECTED" in " ".join(picked_text) and chosen_name in " ".join(picked_text),"saved-pick display uses real model")
	need(grid.get_child_count()==app.season.offers().size() and not app.season.offers().has(offers[0]),"chosen offer no longer visible")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"detached model pick creates no installed save")
	root.queue_free()
	await get_tree().process_frame
	app.free()
	print("DRAFT_CARDS_CONTROLLED failures=",failures," visual_render=false installed_writer=false")
	get_tree().quit(0 if failures==0 else 1)
