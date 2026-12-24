extends Node
## Controlled receipt presentation; never an earned season or Store admission.
const Card=preload("res://src/presentation/ui/season_close_card.gd")
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Owner=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
const Scores=preload("res://league_terminal_progression/driver.gd")
var failures:=0

func need(ok: bool,message: String) -> void:
	if not ok:
		failures+=1
		printerr("SEASON_CLOSE_CARD_FAIL ",message)

func _ready() -> void: call_deferred("exercise")

func exercise() -> void:
	Menu.new().free()
	var fingerprint: String=Catalog.signature()
	print("SEASON_CLOSE_CARD_FINGERPRINT ",fingerprint)
	need(fingerprint=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","verified gameplay identity")
	var generator:=Scores.new()
	var proof: Dictionary=generator._proof("sponsorship",3,"champion")
	var receipt:=ClubSeasonRecord.receipt(proof,true,3)
	generator.free()
	if receipt.is_empty(): need(false,"controlled authored receipt");get_tree().quit(1);return
	var season:=SeasonState.new()
	season.season_seed=4409
	season.league_rules=LeagueRules.capture_tier("sponsorship",3)
	season.build=SeasonBuild.new(4409)
	var owner=Owner._new()
	owner.active="ordinary";owner.session=season
	owner.ordinary_state={"status":"closed","ordinal":11,"last_close":{"id":"controlled-only","ordinal":11,"reason":"complete","receipt":receipt.duplicate(true)}}
	owner.common={"aggregate":{"currency":1589}}
	var banked:=Card.from_owner(owner,season)
	need(banked.get("state")=="banked" and banked.get("receipt",{})==receipt and banked.get("credits")==1589,"read-only exact receipt and bank")
	need(owner.ordinary_state.last_close.receipt==receipt,"no mutation to close record")
	var pending:=Card.from_dynasty({"state":"dynasty_regular_done","dynasty_closed":false,"close_available":true,"ordinal":2,"cash":24,"credits":1589})
	need(pending.get("state")=="pending" and not pending.has("receipt"),"unbanked results never show paid award")
	var abandoned:=Card.view("ORDINARY · SEASON 1","abandoned",17,1589)
	need(not abandoned.is_empty() and not abandoned.has("receipt"),"abandonment no completion payout")
	need(Card.view("CONTROLLED","pending",17,1589,receipt).is_empty(),"pending cannot carry committed award")
	need(Card.view("CONTROLLED","banked",17,1589,{"total":0}).is_empty(),"unverified finish not displayed")
	owner.active="dynasty";owner.status="closed";owner.ordinal=2
	owner.last_close={"id":"controlled-dynasty","ordinal":2,"reason":"complete","receipt":receipt}
	owner.common.last_fold={"id":"other-session","side":"ordinary","ordinal":2,"receipt":receipt}
	need(Card.from_owner(owner,season).is_empty(),"different session fold cannot label current award")
	owner.common.last_fold={"id":"controlled-dynasty","side":"dynasty","ordinal":2,"receipt":receipt}
	var dynasty:=Card.from_owner(owner,season)
	need(dynasty.get("receipt",{})==receipt,"bound shared Dynasty award exact")
	for size: Vector2 in [Vector2(1280,720),Vector2(700,400)]:
		for card: Dictionary in [banked,pending,abandoned,dynasty]:
			if card.is_empty(): need(false,"missing controlled card");continue
			await _layout(card,size)
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	print("SEASON_CLOSE_CARD_CONTROLLED failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)

func _layout(card: Dictionary,size: Vector2) -> void:
	var root:=Control.new();root.size=size;root.theme=ClubhouseTheme.create();add_child(root)
	var body:=VBoxContainer.new();body.size=size;root.add_child(body)
	var panel:=Card.mount(body,card)
	await get_tree().process_frame;await get_tree().process_frame
	need(panel.get_combined_minimum_size().x<=size.x and panel.get_combined_minimum_size().y<=size.y,"card fits requested client")
	var award: Label=panel.find_child("CloseAward",true,false)
	var state: Label=panel.find_child("CloseStatus",true,false)
	need(panel.find_child("CloseCash",true,false).text==str(card.cash) and panel.find_child("CloseCredits",true,false).text==str(card.credits),"exact separate wallets")
	if card.state=="banked":
		need(award!=null and award.text=="+%d CLUB CREDITS BANKED"%card.receipt.total and state.text.contains("CHAMPIONS"),"exact banked title receipt")
	else:
		need(award==null and not state.text.contains("CHAMPIONS") and (state.text.contains("NOT BANKED") if card.state=="pending" else state.text.contains("NO COMPLETION PAYOUT")),"no uncommitted award or title ribbon")
	root.queue_free();await get_tree().process_frame
