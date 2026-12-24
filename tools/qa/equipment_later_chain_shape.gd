extends Node
# Pure later-origin shape regression, not a title or playable save.
const Named=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_named_base.gd")
const Start=preload("res://src/gameplay/season/successor_live_play_v1/common_start.gd")
const Equipment=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_equipment_base.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
func _ready() -> void:
	var pins: Array=[]
	for i: int in range(6): pins.append(("equipment-shape-not-a-page-%d"%i).sha256_text())
	var ok: bool=true
	for route: String in [Named.EQUIPMENT_TO_EARNINGS,Named.EQUIPMENT_TO_D1]:
		var legacy: Dictionary={"offer":{"route":route,"origin_page_sha256":pins[0],"close_page_sha256":pins[1]}}
		ok=ok and Named.page_ids(legacy)==pins.slice(0,2)
		for count: int in [3,6]:
			var longer:=legacy.duplicate(true)
			longer.offer.close_page_sha256=pins[count-1];longer.offer.ordered_title_pages=pins.slice(0,count)
			ok=ok and Named.page_ids(longer)==pins.slice(0,count)
			var bad:=longer.duplicate(true);bad.offer.ordered_title_pages[1]=pins[0]
			ok=ok and Named.page_ids(bad).is_empty()
			bad=longer.duplicate(true);bad.offer.origin_page_sha256=pins[1]
			ok=ok and Named.page_ids(bad).is_empty()
			bad=longer.duplicate(true);bad.offer.close_page_sha256=pins[1]
			ok=ok and Named.page_ids(bad).is_empty()
		var redundant:=legacy.duplicate(true);redundant.offer.ordered_title_pages=pins.slice(0,2)
		ok=ok and Named.page_ids(redundant).is_empty()
	# An earned Equipment title can be later than page 2. Retry source
	# shape must retain that interior pin, not misidentify a prior loss.
	var retry: Dictionary={"offer":{"route":Named.EQUIPMENT_D1_RETRY,"origin_page_sha256":pins[0],
		"prior_title_page_sha256":pins[2],"close_page_sha256":pins[4],"retry_pages":pins.slice(0,5)}}
	ok=ok and Named.page_ids(retry)==pins.slice(0,5)
	var invalid:=retry.duplicate(true);invalid.offer.prior_title_page_sha256=pins[4]
	ok=ok and Named.page_ids(invalid).is_empty()
	invalid=retry.duplicate(true);invalid.offer.prior_title_page_sha256=pins[5]
	ok=ok and Named.page_ids(invalid).is_empty()
	var original: Dictionary={"offer":{"route":Named.EQUIPMENT_D1_RETRY,"origin_page_sha256":pins[0],
		"prior_title_page_sha256":pins[1],"close_page_sha256":pins[2]}}
	ok=ok and Named.page_ids(original)==pins.slice(0,3)
	for count: int in [2,3,6]:
		var basis: Dictionary={"ordinal":count+1,"common_sequence":count}
		var origin: Dictionary={"kind":Start.EQUIPMENT_D1_CHAIN_ARCHIVED,"ordered_sha256":pins.slice(0,count)}
		ok=ok and Start._equipment_d1_earned_chain_shape(basis,origin)
		var bad:=origin.duplicate(true);bad.ordered_sha256[1]=pins[0]
		ok=ok and not Start._equipment_d1_earned_chain_shape(basis,bad)
		bad=origin.duplicate(true);bad.ordered_sha256[1]="not-a-pin"
		ok=ok and not Start._equipment_d1_earned_chain_shape(basis,bad)
		basis.ordinal+=1;ok=ok and not Start._equipment_d1_earned_chain_shape(basis,origin)
		basis.ordinal-=1;basis.common_sequence-=1;ok=ok and not Start._equipment_d1_earned_chain_shape(basis,origin)
	# Structural retry descriptor only. No actual season or title is
	# created, and the native loss reducer cannot proceed without one.
	var base: Dictionary={"kind":Equipment.DRAFT_KIND,"version":1,"head":{},"current":{},"aggregate":{},
		"offer":{"kind":Equipment.RETRY_KIND,"source_close":"shape-only","source_session_sha256":pins[0],
		"previous_head_sha256":pins[1],"head_sha256":pins[2],"page_sha256":pins[3],
		"source_league":"equipment","source_tier":0,"league":"equipment","tier":0,"basis_sha256":pins[4]}}
	ok=ok and Equipment._draft_shape(base) and Equipment.stage_base_retry(base,null).is_empty()
	var wrong:=base.duplicate(true);wrong.offer.source_league="dugout"
	ok=ok and not Equipment._draft_shape(wrong)
	wrong=base.duplicate(true);wrong.offer.kind=Equipment.KIND
	ok=ok and not Equipment._draft_shape(wrong)
	wrong=base.duplicate(true);wrong.offer.kind=Equipment.KIND;wrong.offer.source_league="dugout"
	ok=ok and Equipment._draft_shape(wrong)
	wrong=base.duplicate(true);wrong.opening_shop=[{}]
	ok=ok and not Equipment._draft_shape(wrong)
	# The qualified Base retry is now enabled; a null app and empty source still cannot write.
	ok=ok and App.INSTALLED_EQUIPMENT_BASE_RETRY_ENABLED and Store.start_installed_equipment_base_retry(null,PackedByteArray()).is_empty()
	# Loss wire classifications do not create a terminal or a title.
	ok=ok and Named.equipment_d1_loss_receipt("missed",0)=="missed"
	ok=ok and Named.equipment_d1_loss_receipt("semifinal_exit",1)=="semifinal"
	ok=ok and Named.equipment_d1_loss_receipt("final_runner_up",2)=="runner_up"
	ok=ok and Named.equipment_d1_loss_receipt("final_champion",2).is_empty()
	ok=ok and Named.equipment_d1_loss_receipt("semifinal_exit",0).is_empty()
	ok=ok and Named.equipment_d1_loss_receipt("final_runner_up",1).is_empty()
	# Recovery candidate is wired, but a shape-only route has no save authority.
	ok=ok and Store.EQUIPMENT_D1_PLAYOFF_LOSS_ENABLED
	for finish: String in ["missed","semifinal_exit","final_runner_up","final_champion","unfinished"]:
		for count: int in range(4):
			var journal: Array=[]
			for ignored: int in range(count): journal.append({})
			ok=ok and Store._equipment_d1_loss_route({"playoffs":journal},finish)==Named.equipment_d1_loss_receipt(finish,count)
	ok=ok and Store._equipment_d1_loss_route({"playoffs":"not-a-journal"},"missed").is_empty()
	ok=ok and Store.complete_installed_equipment_d1_missed(null).is_empty()
	ok=ok and Store.start_installed_equipment_d1_retry(null,PackedByteArray()).is_empty()
	ok=ok and Named.seal_equipment_d1_missed({},null).is_empty()
	# Recovery UI selector only: a controlled projection can describe the
	# expected button shape, but it is never a valid title archive/writer.
	ok=ok and App.INSTALLED_EQUIPMENT_DYNASTY_ENABLED
	var title_view: Dictionary={"state":"equipment_d3_closed","equipment_d3_rollover_available":true,
		"season_close":{"award":{"finish":"champion"},"aggregate":{"titles":{"equipment:3":true}}}}
	ok=ok and App._equipment_dynasty_title_view(title_view)
	for finish: String in ["missed","semifinal","runner_up","unfinished"]:
		var bad:=title_view.duplicate(true);bad.season_close.award.finish=finish
		ok=ok and not App._equipment_dynasty_title_view(bad)
	var wrong_title:=title_view.duplicate(true);wrong_title.season_close.aggregate.titles={"sponsorship:3":true}
	ok=ok and not App._equipment_dynasty_title_view(wrong_title)
	var wrong_state:=title_view.duplicate(true);wrong_state.state="equipment_d3_final_paid"
	ok=ok and not App._equipment_dynasty_title_view(wrong_state)
	var closed_gate:=title_view.duplicate(true);closed_gate.equipment_d3_rollover_available=false
	ok=ok and not App._equipment_dynasty_title_view(closed_gate) and not App._equipment_dynasty_title_view({})
	ok=ok and Store.write_installed_equipment_dynasty_birth(null,PackedByteArray()).is_empty()
	var typed: Dictionary={"kind":Store.DYNASTY_EQUIPMENT_ORIGIN_KIND,"version":1,"league":"equipment",
		"ordinal":5,"pages":pins.slice(0,5),"bytes":1}
	ok=ok and Store._dynasty_equipment_origin_head(typed) and Store._dynasty_equipment_origin_parts(typed,{}).is_empty()
	ok=ok and Store._dynasty_equipment_origin_replay({"head":typed,"current":{},"pages":[]},[]).is_empty()
	typed.pages[1]=typed.pages[0]
	ok=ok and not Store._dynasty_equipment_origin_head(typed)
	# A later legitimate Equipment title may place the first Earnings
	# close beyond page 3. Subsequent Earnings routes retain all pins.
	for route: String in [Named.EARNINGS_BASE_RETRY,Named.EARNINGS_TO_D1]:
		var later: Dictionary={"offer":{"route":route,"retry_pages":pins.slice(0,5)}}
		ok=ok and Named.page_ids(later)==pins.slice(0,5)
		later.offer.retry_pages[2]=pins[0]
		ok=ok and Named.page_ids(later).is_empty()
	print("Equipment earned successor ordered chain shape: ",ok)
	get_tree().quit(0 if ok else 1)
