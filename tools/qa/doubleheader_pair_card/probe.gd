extends Node
## Controlled presentation fixture only: authored schedule, direct score rows, no settlement.
const Pair=preload("res://src/presentation/ui/doubleheader_pair_card.gd")
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
var failures:=0

func need(ok: bool,message: String) -> void:
	if not ok:
		failures+=1
		printerr("DOUBLEHEADER_PAIR_CARD_FAIL ",message)

func _ready() -> void:
	call_deferred("exercise")

func exercise() -> void:
	Menu.new().free()
	var fingerprint: String=Catalog.signature()
	print("DOUBLEHEADER_PAIR_CARD_FINGERPRINT ",fingerprint)
	need(fingerprint=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","verified gameplay identity")
	var season:=SeasonState.create_closed_league(4409,LeagueRules.capture("doubleheader"),true)
	if season==null: need(false,"authored Doubleheader draft");get_tree().quit(1);return
	for i: int in range(4):
		need(not season.offers().is_empty() and season.choose_player(season.offers()[0]),"real legal draft selection")
	var opened:=Pair.from_season(season,"doubleheader_draft",100,2)
	need(not opened.is_empty() and opened.get("pair")==1 and opened.get("cash")==season.cash() and opened.get("credits")==100,"opening exact budget and pair")
	if opened.is_empty(): get_tree().quit(1);return
	for leg: Dictionary in opened.legs:
		for row: Dictionary in leg.matches:
			need(row.status=="UPCOMING" and row.score.is_empty(),"unplayed fixture has no score or payout")
	# These are deliberately controlled score rows, not actual games, rewards,
	# or authenticated history. Exercise exact field projection and chronology.
	for f: Dictionary in season.schedule:
		if int(f.round)>=3: continue
		var row: Dictionary=f.duplicate(true)
		row.away_runs=int(f.id)+1;row.home_runs=0
		season.results.append(row)
	season.round_index=3
	var paid:=Pair.from_season(season,"doubleheader_paid",100,2)
	need(not paid.is_empty() and paid.get("pair")==2 and paid.get("round")==3 and not paid.get("carry_ready",true),"current pair and no fabricated carry without paid workload")
	if paid.is_empty(): get_tree().quit(1);return
	var matches: Array=paid.legs[0].matches
	need(matches.size()==3 and matches[0].id==6 and matches[1].id==7 and matches[2].id==8,"first leg schedule chronology")
	need(matches[0].score==[7,0] and matches[0].status=="PAID","named controlled paid score")
	for row: Dictionary in paid.legs[1].matches:
		need(row.status=="UPCOMING" and row.score.is_empty(),"return leg unplayed")
	var previous:=season.results.duplicate(true)
	var before_build:=season.build.to_data()
	need(Pair.from_season(season,"doubleheader_paid",100,2)==paid and season.results==previous and season.build.to_data()==before_build,"view is read-only")
	# Current held managed result and a single saved CPU report.
	var human: Dictionary={}
	var cpu: Dictionary={}
	for f: Dictionary in season.schedule:
		if int(f.round)!=3: continue
		if 0 in [f.away,f.home]: human=f
		elif cpu.is_empty(): cpu=f
	if human.is_empty() or cpu.is_empty(): need(false,"exact return fixtures");get_tree().quit(1);return
	season.physical.pending={"human":[human.id,2,3],"reports":[{"fixture":cpu.id,"report":{"physical":{"away_runs":4,"home_runs":5}}}]}
	var held:=Pair.from_season(season,"doubleheader_held",100,2)
	need(not held.is_empty(),"held return shape")
	if not held.is_empty():
		for row: Dictionary in held.legs[1].matches:
			if row.id==human.id: need(row.score==[2,3] and row.status=="SAVED · UNPAID","managed held score")
			elif row.id==cpu.id: need(row.score==[4,5] and row.status=="SAVED · UNPAID","saved CPU score")
			else: need(row.score.is_empty() and row.status=="UPCOMING","missing CPU report never inferred")
	season.physical.pending={}
	# A waiting first leg is not the next pair boundary. The reset label
	# belongs only after an actually paid second leg.
	season.results.assign(previous.filter(func(row: Dictionary)->bool: return int(row.round)<2))
	season.round_index=2
	var first_leg: Dictionary={}
	for f: Dictionary in season.schedule:
		if int(f.round)==2 and 0 in [f.away,f.home]: first_leg=f;break
	season.physical.pending={"human":[first_leg.id,1,2],"reports":[]}
	var pending_first:=Pair.from_season(season,"doubleheader_held",100,2)
	var isolated:=VBoxContainer.new();add_child(isolated)
	if not pending_first.is_empty():
		var waiting:=Pair.mount(isolated,pending_first)
		need(waiting.find_child("CarryHeading",true,false)==null,"unpaid first leg never announces next pair reset")
	else: need(false,"held first-leg card")
	isolated.queue_free();await get_tree().process_frame
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		await _layout(paid,size)
		if not held.is_empty(): await _layout(held,size)
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	print("DOUBLEHEADER_PAIR_CARD_CONTROLLED failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)

func _layout(view: Dictionary,size: Vector2) -> void:
	var root:=Control.new();root.size=size;root.theme=ClubhouseTheme.create()
	add_child(root)
	var scroll:=ScrollContainer.new();scroll.size=size;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var body:=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var action:=Button.new();action.text="PLAY NEXT GAME";body.add_child(action);ClubhouseTheme.primary(action)
	var panel:=Pair.mount(body,view)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: GridContainer=panel.find_child("PairLegs",true,false)
	need(grid!=null and grid.columns==(2 if size.x>=1000 else 1),"normal/compact pair columns")
	need(panel.get_combined_minimum_size().x<=size.x and panel.get_global_rect().end.x<=root.get_global_rect().end.x+1,"pair fits client width")
	need(action.get_global_rect().end.y<=size.y and action.get_index()<panel.get_index(),"next action visible before long card")
	need(panel.find_child("SeasonCash",true,false).text=="SEASON CASH  %d"%view.cash and panel.find_child("ClubCredits",true,false).text=="CLUB CREDITS  %d"%view.credits,"separate exact wallets")
	root.queue_free()
	await get_tree().process_frame
