extends Node
# Private development-mode generated QA only; never install as player launcher.
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Adapter=preload("res://src/gameplay/season/successor_dynasty_owner_v1/session_adapter.gd")
const SEED:=219734
const MARKER:="user://qa-dynasty-hub-synthetic-only"
const WITNESS:="user://qa-hub-purchase.json"

func check(ok: bool, label: String) -> bool:
	if not ok:
		printerr("DYNASTY_HUB_NATIVE_FAIL ",label)
		get_tree().quit(5)
	return ok

func pair() -> Array[String]:
	return [FileAccess.get_sha256(Store.PATH),FileAccess.get_sha256(Store.PATH+".bak")]

func scores(s: SeasonState) -> Array:
	var result: Array=[]
	for row: Dictionary in s.results: result.append([int(row.id),int(row.away_runs),int(row.home_runs)])
	return result

func idle(app: Variant) -> bool:
	var end:=Time.get_ticks_msec()+300000
	while app._busy and Time.get_ticks_msec()<end:
		await get_tree().process_frame
	return not app._busy

func round_once(app: Variant, index: int) -> bool:
	if not check(app._owned() and app.season.round_index==index and app.season.physical.pending.is_empty(),"paid opening boundary"): return false
	var prior:=scores(app.season)
	var cash_before: int=app.season.cash()
	app.play_next()
	var lab: PitchBatLab=app.lab
	if not check(is_instance_valid(lab) and lab._match_state!=null,"managed Dynasty game opened"): return false
	for frame: int in range(1800):
		if not lab._match_presentation_director.blocks_gameplay(): break
		await get_tree().physics_frame
	if not check(not lab._match_presentation_director.blocks_gameplay(),"intro handed back control"): return false
	lab._automation=MatchAutomation.new()
	lab._automation.seed=Adapter.fixtures("dynasty").seed_for(app.season,app.season.pending_fixture())
	lab._automation.presentation_enabled=true
	lab._automation.begin(lab)
	print("DYNASTY_HUB_NATIVE_ROUND_STARTED ",index)
	for frame: int in range(100000):
		await get_tree().physics_frame
		if lab._match_state.phase==MatchState.Phase.GAME_END and lab._automation!=null and not lab._home_run.presentation_pending(lab):
			lab._automation=null
			PitchBatLabFeelSupport.begin_match_outro(lab)
		if lab._match_state.phase==MatchState.Phase.GAME_END and lab._match_presentation_director.mode==MatchPresentationDirector.Mode.OUTRO_HOLD: break
	if not check(lab._match_state.phase==MatchState.Phase.GAME_END,"actual managed final"): return false
	var display: Array[int]=[lab._match_state.away_team.runs,lab._match_state.home_team.runs]
	var control: Button=app._continue
	for frame: int in range(300):
		if control.is_visible_in_tree() and not control.disabled: break
		await get_tree().process_frame
	if not check(control.is_visible_in_tree() and not control.disabled and control.pressed.is_connected(Callable(app,"finish_game")),"actual linked result action"): return false
	control.pressed.emit()
	var human: Array=app.season.physical.pending.get("human",[])
	if not check(await idle(app) and human.size()>=12 and ClubCareer.same(display,human.slice(1,3)) and app.season.cash()==cash_before,"held score unpaid"): return false
	print("DYNASTY_HUB_NATIVE_HELD ",index," ",JSON.stringify(display))
	for i: int in range(1,3):
		app.resume_round()
		if not check(await idle(app) and app.season.physical.pending.reports.size()==i and app.season.cash()==cash_before,"CPU result held"): return false
		print("DYNASTY_HUB_NATIVE_CPU ",index," ",i)
	app.resume_round()
	if not check(await idle(app) and app._owned() and app.season.round_index==index+1 and app.season.physical.pending.is_empty() and app.season.results.size()==(index+1)*3 and ClubCareer.same(scores(app.season).slice(0,prior.size()),prior) and app.season.cash()>cash_before,"one normal Dynasty payout"): return false
	var paid:=pair()
	app.resume_round()
	return check(pair()==paid,"duplicate payout inert")

func find_gear(window: SeasonShopWindow) -> Button:
	for node: Node in window.find_children("*","Button",true,false):
		if node is Button and node.is_visible_in_tree() and not node.disabled and node.has_meta("gear_offer"):
			var command: Dictionary=node.get_meta("shop_command",{})
			if command.get("op")=="equip" and command.get("replace","").is_empty() and node.get_meta("shop_quote",{}).get("ok",false): return node
	return null

func gear_receipt(s: SeasonState) -> Dictionary:
	for receipt: Dictionary in s.build.view().wallet.gear.values():
		if not receipt.is_empty(): return receipt
	return {}

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if not check(OS.get_environment("WIFFALTRO_DYNASTY_ENGINEERING")=="1" and OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and not Store.LeagueAdmission.starter_feature() and FileAccess.get_file_as_string(MARKER)=="generated disposable hub QA\n" and not FileAccess.file_exists(Store.INSTALLED_PATH),"private synthetic development profile"): return
	var app: Variant=App.new()
	add_child(app)
	await get_tree().process_frame
	if not check(app.DYNASTY_HUB_SALE_ENABLED and not Store.occupied(),"fresh candidate, hub test enabled only in isolated source"): return
	app.select_league("dynasty")
	app.create_fresh(SEED)
	if not check(app.season!=null and app.career_owner.active=="dynasty" and app.season.picks.is_empty(),"legal development Dynasty start"): return
	for i: int in range(4):
		var options: Array[String]=app.season.offers()
		if not check(not options.is_empty(),"authored pick"): return
		app.draft(options[0])
	if not await round_once(app,0): return
	var prior:=scores(app.season)
	var cash_before: int=app.season.cash()
	app.open_shop()
	await get_tree().process_frame
	var shop: SeasonShopWindow
	for child: Node in app.menu.get_children():
		if child is SeasonShopWindow and child.visible and not child.is_queued_for_deletion(): shop=child
	if not check(shop!=null,"real Shop opened"): return
	var action:=find_gear(shop)
	if not check(action!=null,"affordable actual gear offer"): return
	action.pressed.emit()
	if not check(shop._confirm.visible,"purchase review visible"): return
	shop._confirm.confirmed.emit()
	await get_tree().process_frame
	var receipt:=gear_receipt(app.season)
	if not check(not receipt.is_empty() and int(receipt.paid)>0 and app.season.cash()==cash_before-int(receipt.paid) and ClubCareer.same(scores(app.season),prior),"real gear bought once"): return
	shop._back.pressed.emit()
	await get_tree().process_frame
	var witness:=FileAccess.open(WITNESS,FileAccess.WRITE)
	if not check(witness!=null,"purchase witness"): return
	witness.store_string(JSON.stringify({"pair":pair(),"receipt":receipt,"scores":prior,"cash":app.season.cash()}))
	witness.close()
	print("DYNASTY_HUB_NATIVE_PURCHASE_PASS ",JSON.stringify({"item":receipt.item,"price":receipt.paid,"cash":app.season.cash(),"scores":prior}))
	get_tree().quit()
