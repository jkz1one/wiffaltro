extends Node
## Controlled source-only blank menu layout with actual admission policy.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
const Admission=preload("res://src/gameplay/season/successor_dynasty_owner_v1/league_admission.gd")
const Unlocks=preload("res://src/gameplay/season/league_unlocks.gd")

# This test selects the public menu presentation without starting a game
# or simulating an installed-launch authorization. The installed launcher
# is qualified separately on the exact occupied synthetic Career.
class BlankApp:
	extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd"
	const Policy=preload("res://src/gameplay/season/successor_dynasty_owner_v1/league_admission.gd")
	var evaluated: int=0
	func starter_player() -> bool: return true
	func league_entry_state(league: String,tier: int=0) -> String:
		evaluated+=1
		return Policy.state(league,tier,{})
	func league_entry_reason(league: String,tier: int=0) -> String:
		return Policy.reason(league,tier,{})

var failures:=0
func need(ok: bool,message: String) -> void:
	if not ok:
		failures+=1
		printerr("CLUBHOUSE_HOME_FAIL ",message)

func _ready() -> void: call_deferred("exercise")

func exercise() -> void:
	var fingerprint: String=Catalog.signature()
	print("CLUBHOUSE_HOME_FINGERPRINT ",fingerprint)
	need(fingerprint=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","verified gameplay identity")
	var app:=BlankApp.new()
	app.selected_league="standard"
	var menu:=Menu.new()
	app.menu=menu
	get_tree().root.size=Vector2i(1280,720)
	var host:=Control.new()
	add_child(host)
	host.size=Vector2(1280,720)
	host.add_child(menu)
	menu.build(app)
	var field_mark:Control=menu.get_node_or_null("CareerFieldMark")
	need(field_mark!=null and field_mark is Menu.CareerFieldMark and field_mark.mouse_filter==Control.MOUSE_FILTER_IGNORE and field_mark.get_index()==0,"successor replaces legacy backdrop without intercepting input")
	need(StadiumNpcPublicRuntime.source_qualified(),"unchanged reviewed whole-source package gate")
	var reviewed:Dictionary=StadiumNpcPublicRuntime.SOURCE_PINS.duplicate()
	var profile=StadiumNpcSourceQualification.PROFILE
	reviewed.merge(profile.REPLACEMENTS,true)
	reviewed.merge(profile.DEPENDENCIES,true)
	need(reviewed.size()==1246 and StadiumNpcSourceQualification.baseline_digest(reviewed)=="75b62f6ccd0ffda4c694560d081bf41652a5d2d8631e4cb58a774e6814a8ebd1","same Forward reviewed inventory and digest")
	var broad_sha:String=StadiumPoolPartyAssetIntegrity.source_sha256()
	need(broad_sha.length()==64,"recursive asset source digest available")
	print("CLUBHOUSE_HOME_REVIEWED_GATE count=",reviewed.size()," digest=",StadiumNpcSourceQualification.baseline_digest(reviewed)," raw_project_sha=",FileAccess.get_sha256("res://project.godot"))
	# Player copy must change only the display, not the App's notice value,
	# recovery guard or any admission selector.
	var raw_notice:String="The purchase needs verification. Open Continue to check the exact save."
	app.notice=raw_notice
	menu.render()
	await get_tree().process_frame
	await get_tree().process_frame
	var warning:Label=menu._layout.get_child(3) as Label
	need(warning!=null and warning.text=="Your purchase needs to be checked. Choose Continue before buying again." and app.notice==raw_notice,"readable notice leaves exact App state intact")
	need(Menu.player_career_copy("NPC game complete, but its result is not saved yet. Resume to retry the checkpoint.")=="The computer game is finished, but the result is not saved. Resume to try saving again.","round save notice is clear")
	need(Menu.player_career_copy("Provisional balance: up to 2 above-authored points per stat; 1 mastery per known pitch.").contains("up to 2 earned points per rating and 1 mastery level per known pitch"),"Dynasty copy keeps precise decay rules")
	app.notice=""
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		host.size=size
		await get_tree().process_frame
		need(is_equal_approx(menu.size.x,size.x),"menu uses requested client width")
		app.evaluated=0
		menu.render()
		await get_tree().process_frame
		await get_tree().process_frame
		var entry: Control=menu.find_child("CareerEntry",true,false)
		var grid: GridContainer=menu.find_child("LeagueDirectory",true,false)
		var starters: Control=menu.find_child("StarterLeagues",true,false)
		need(is_instance_valid(entry) and is_instance_valid(starters) and starters.get_child_count()==2
			and grid==null and app.evaluated==3,"focused fresh entry; two playable starters; progression collapsed")
		if entry==null: continue
		var action: Button=null
		for child: Node in entry.find_children("*","Button",true,false):
			if child.text=="NEW STANDARD BASE CAREER": action=child; break
		need(action!=null and not action.disabled and action.get_theme_stylebox("focus").border_color==ClubhouseTheme.INK,
			"selected new career is primary")
		need(action!=null and action.icon!=null and action.icon.get_size()==Vector2(24,24) and action.get_meta("clubhouse_glyph","")=="draft","new career has an explicit labelled draft glyph")
		var disclosure: Button=null
		for child: Node in menu._body.get_children():
			if child is Button and child.text=="VIEW LEAGUE PROGRESSION":disclosure=child;break
		need(disclosure!=null and disclosure.icon!=null and disclosure.get_meta("clubhouse_glyph","")=="trophy","league directory uses labelled trophy glyph")
		var header: Label=menu._layout.get_child(1)
		need(header.get_theme_font("font") is FontVariation and header.get_theme_stylebox("normal").border_width_left==4,"native styled masthead without additional row")
		var board: GridContainer=menu.find_child("CareerStartBoard",true,false)
		need(board!=null and board.columns==(2 if size.x>=920 else 1) and board.get_global_rect().end.x<=size.x+1,"fresh board responsive without overflow")
		var scroll: ScrollContainer=menu._body.get_parent()
		print("CLUBHOUSE_HOME_BOARD size=",size," board=",board.get_global_rect() if board!=null else Rect2()," scroll=",scroll.get_global_rect()," action=",action.get_global_rect() if action!=null else Rect2())
		need(action!=null and scroll.get_global_rect().encloses(action.get_global_rect()),"fresh start action is inside its unscrolled viewport")
		menu._toggle_league_directory()
		await get_tree().process_frame
		await get_tree().process_frame
		grid=menu.find_child("LeagueDirectory",true,false)
		need(is_instance_valid(grid) and grid.get_child_count()==9 and app.evaluated==51,"disclosure keeps all nine and every tier")
		if grid==null: continue
		var ids: Array=[]
		for panel: Node in grid.get_children():
			var league: String=panel.get_meta("league","")
			ids.append(league)
			var buttons:=panel.find_children("*","Button",true,false)
			need(buttons.size()==int(Admission.state(league,0,{})=="playable"),"selection only if actual rule allows "+league)
		need(ids==Unlocks.IDS,"all authored league IDs in order")
		need(grid.columns==(2 if size.x>=1000 else 1),"responsive directory columns")
		need(grid.get_global_rect().end.x<=size.x+1,"no horizontal overflow")
		entry=menu.find_child("CareerEntry",true,false)
		need(entry!=null and entry.get_index()<grid.get_index(),"selected career remains above directory")
		menu._toggle_league_directory()
		await get_tree().process_frame
		need(menu.find_child("LeagueDirectory",true,false)==null,"closing disclosure removes long scroll")
	# Unverified owned-save preview must show requirements, never call access
	# checks or render a selection button; no fake title flags are introduced.
	menu._screen("home","WIFFALTRO","YOUR CLUB. YOUR SEASON.")
	app.evaluated=0
	menu._earned_leagues(false)
	await get_tree().process_frame
	var preview: GridContainer=menu.find_child("LeagueDirectory",true,false)
	need(preview!=null and preview.get_child_count()==9 and app.evaluated==0 and preview.find_children("*","Button",true,false).is_empty(),"cold preview requirements only")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	host.queue_free();await get_tree().process_frame;app.free()
	print("CLUBHOUSE_HOME_CONTROLLED failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)
