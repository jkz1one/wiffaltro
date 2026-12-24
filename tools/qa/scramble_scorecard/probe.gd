extends Node
## Controlled read-only UI data and container geometry. Headless, not rendered proof.
const Card=preload("res://src/presentation/ui/scramble_scorecard.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
var failures:=0

func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("SCRAMBLE_SCORECARD_FAIL ",label)

func _ready() -> void:
	call_deferred("exercise")

func exercise() -> void:
	Menu.new().free()
	var draft:=SeasonState.new()
	draft.season_seed=8107
	draft.league_rules=LeagueRules.capture_tier("scramble",0,8107)
	draft.build=SeasonBuild.new(8107)
	draft.physical=SeasonPhysicalFixtures.new()
	need(draft.build._bank.enable_league_rules(draft.league_rules),"real authored payout policy")
	for i: int in range(6): draft.teams.append({"name":SeasonState.TEAM_NAMES[i],"draw":float(i)/6.0})
	draft._build_schedule()
	var fixture: Dictionary={}
	for row: Dictionary in draft.schedule:
		if 0 in [row.away,row.home]:
			fixture=row.duplicate(true);break
	need(not fixture.is_empty(),"actual league schedule")
	if fixture.is_empty(): get_tree().quit(1);return
	var away_runs: int=24 if fixture.away==0 else 23
	var home_runs: int=24 if fixture.home==0 else 23
	var result:=fixture.duplicate(true);result.away_runs=away_runs;result.home_runs=home_runs
	var pending: Array=[fixture.id,away_runs,home_runs]
	pending.resize(13)
	draft.physical.pending={"human":pending}
	var held:=Card.from_season(draft,false)
	need(not held.is_empty() and not held.get("paid",true) and held.get("cash")==0 and not held.has("game_income"),"held result never displays payout")
	need(held.get("away")==draft.teams[fixture.away].name and held.get("home")==draft.teams[fixture.home].name,"named native columns")
	need(held.get("away_runs")==away_runs and held.get("home_runs")==home_runs and held.get("won")==true,"exact held score and outcome")
	var before_pending:=draft.physical.pending.duplicate(true)
	need(Card.from_season(draft,true).is_empty(),"unsettled has no paid card")
	need(draft.physical.pending==before_pending,"read-only projection")
	draft.physical.pending={}
	draft.player_results.append(result.duplicate(true))
	var paid:=draft.build._bank.commit({"id":"game:%d"%fixture.id,"rev":0,"op":"reward","game":fixture.id,"win":true})
	need(paid.get("ok",false),"controlled actual reward reducer")
	var receipt:=Card.from_season(draft,true)
	need(receipt.get("paid",false) and receipt.get("game_income")==18 and receipt.get("cash")==18,"actual game income from exact bank record")
	var journal:=draft.build._bank.to_data()
	need(Card.from_season(draft,true)==receipt and draft.build._bank.to_data()==journal,"repeated view never changes receipt")
	# A consumed balance is not the game income. A fake paid result mismatch is refused.
	draft.player_results[-1].away_runs=home_runs
	draft.player_results[-1].home_runs=away_runs
	need(Card.from_season(draft,true).is_empty(),"wrong outcome cannot claim paid reward")
	draft.player_results[-1]=result
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		for view: Dictionary in [held,receipt]:
			await _layout(view,size)
	var secondary:=Button.new()
	secondary.theme=ClubhouseTheme.create()
	add_child(secondary)
	var primary:=Button.new();primary.theme=secondary.theme
	add_child(primary)
	await get_tree().process_frame
	ClubhouseTheme.primary(primary)
	var primary_focus: StyleBoxFlat=primary.get_theme_stylebox("focus")
	var secondary_focus: StyleBoxFlat=secondary.theme.get_stylebox("focus","Button")
	need(primary_focus.border_color==ClubhouseTheme.INK and not primary_focus.draw_center and primary_focus.border_width_top==3,"primary dark focus boundary")
	need(secondary_focus.border_color==ClubhouseTheme.GOLD and not secondary_focus.draw_center,"secondary gold focus retained")
	primary.free();secondary.free()
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save created")
	print("SCRAMBLE_SCORECARD_LAYOUT checks=2_sizes_held_paid failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)

func _layout(view: Dictionary,size: Vector2) -> void:
	var root:=Control.new();root.size=size;root.theme=ClubhouseTheme.create()
	add_child(root)
	var body:=VBoxContainer.new();body.size=size;root.add_child(body)
	var panel:=Card.mount(body,view)
	await get_tree().process_frame
	await get_tree().process_frame
	need(panel.get_combined_minimum_size().x<=size.x and panel.get_combined_minimum_size().y<=size.y,"card fits "+str(size))
	for id: String in ["AwayClub","HomeClub","AwayScore","HomeScore","PaymentStatus","CashReceipt"]:
		var label: Label=panel.find_child(id,true,false)
		need(label!=null and not label.text.is_empty() and label.get_global_rect().end.x<=root.get_global_rect().end.x+1,"visible layout "+id)
	var status: Label=panel.find_child("PaymentStatus",true,false)
	var cash: Label=panel.find_child("CashReceipt",true,false)
	need(("PAID" in status.text)==bool(view.paid) and ("PAYOUT PENDING" in status.text)==not bool(view.paid),"explicit paid/unpaid text")
	need(("GAME PAYOUT" in cash.text)==bool(view.paid),"no pending credit displayed")
	root.queue_free()
	await get_tree().process_frame
