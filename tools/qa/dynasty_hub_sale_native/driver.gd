extends Node
# Private development-mode generated QA only; never install as player launcher.
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Adapter=preload("res://src/gameplay/season/successor_dynasty_owner_v1/session_adapter.gd")
const SEED:=219734
const MARKER:="user://qa-dynasty-hub-synthetic-only"
const WITNESS:="user://qa-hub-purchase.json"
const NEXT:="user://qa-hub-second-paid.json"
const SOLD:="user://qa-hub-sold.json"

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

func managed_held_once(app: Variant,index: int) -> bool:
	if not check(app._owned() and app.season.round_index==index and app.season.physical.pending.is_empty(),"paid opening boundary"): return false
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
	if not check(await idle(app),"managed result save completed"): return false
	var human: Array=app.season.physical.pending.get("human",[])
	if not check(human.size()>=12 and ClubCareer.same(display,human.slice(1,3)) and app.season.cash()==cash_before,"held score unpaid"): return false
	print("DYNASTY_HUB_NATIVE_HELD ",index," ",JSON.stringify(display))
	return true

func round_once(app: Variant,index: int) -> bool:
	var prior:=scores(app.season)
	var cash_before: int=app.season.cash()
	if not await managed_held_once(app,index): return false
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

func button(root: Node, caption: String) -> Button:
	if root is Button and root.text==caption and root.is_visible_in_tree() and not root.disabled: return root
	for child: Node in root.get_children():
		var found:=button(child,caption)
		if found!=null: return found
	return null

func restore_checkpoint(app: Variant, expected: Dictionary, round_index: int) -> bool:
	if not check(expected.get("pair",[])==pair() and not pair().has(""),"exact saved checkpoint"): return false
	var resume:=button(app,"CONTINUE SAVED CAREER")
	if not check(resume!=null,"normal private Continue control"): return false
	resume.pressed.emit()
	if not check(await idle(app) and app._owned() and app.career_owner.active=="dynasty" and app.season.season_seed==SEED and app.season.picks.size()==4 and app.season.round_index==round_index and app.season.physical.pending.is_empty(),"cold Dynasty restored"): return false
	return check(pair()==expected.pair and ClubCareer.same(scores(app.season),expected.scores) and app.season.cash()==int(expected.cash),"no restore write; exact scores and Cash")

func second_stage(app: Variant) -> void:
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(WITNESS))
	if not check(expected is Dictionary,"purchase witness exists"): return
	if not await restore_checkpoint(app,expected,1): return
	var receipt: Dictionary=gear_receipt(app.season)
	if not check(ClubCareer.same(receipt,expected.receipt),"purchased exact receipt restored"): return
	if not await round_once(app,1): return
	if not check(not app.season.build._visit.open and not SeasonOwnership._owned(app.season.build._bank.view(),receipt.id).is_empty(),"natural next visit closed; same receipt owned"): return
	var witness:=FileAccess.open(NEXT,FileAccess.WRITE)
	if not check(witness!=null,"second paid witness"): return
	witness.store_string(JSON.stringify({"pair":pair(),"receipt":receipt,"scores":scores(app.season),"cash":app.season.cash()}))
	witness.close()
	print("DYNASTY_HUB_NATIVE_SECOND_PAID_PASS ",JSON.stringify({"cash":app.season.cash(),"scores":scores(app.season)}))
	get_tree().quit()

func sale_stage(app: Variant) -> void:
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(NEXT))
	if not check(expected is Dictionary,"second paid witness exists"): return
	if not await restore_checkpoint(app,expected,2): return
	var receipt: Dictionary=gear_receipt(app.season)
	if not check(ClubCareer.same(receipt,expected.receipt) and not app.season.build._visit.open,"exact purchased receipt; next visit not opened"): return
	var before:=pair()
	var cash: int=app.season.cash()
	var prior:=scores(app.season)
	var refund:=floori(float(receipt.paid)/2.0)
	var entry: Button=app.loadout.entry
	await get_tree().process_frame
	if not check(entry.is_visible_in_tree() and not entry.disabled,"normal Equipped entry"): return
	entry.pressed.emit()
	await get_tree().process_frame
	var tile: Button=null
	for found: Node in app.loadout.find_children("*","Button",true,false):
		if found is Button and found.is_visible_in_tree() and found.has_meta("loadout_row") and found.get_meta("loadout_row").get("receipt")==receipt.id:
			tile=found
			break
	if not check(tile!=null,"actual owned gear tile"): return
	tile.pressed.emit()
	await get_tree().process_frame
	var review:=button(app.loadout,"REVIEW SALE")
	if not check(app.loadout.shade.visible and review!=null,"actual between-game sale action"): return
	review.pressed.emit()
	await get_tree().process_frame
	var dialog: ConfirmationDialog=app.loadout._hub_sale_dialog
	if not check(is_instance_valid(dialog) and dialog.visible and app.loadout._hub_sale_quote.receipt==receipt.id and int(app.loadout._hub_sale_quote.refund)==refund,"exact shown refund review"): return
	dialog.canceled.emit()
	await get_tree().process_frame
	if not check(pair()==before and app.season.cash()==cash and app.loadout._hub_sale_token==null,"cancel left receipt and slots unchanged"): return
	review=button(app.loadout,"REVIEW SALE")
	if not check(review!=null,"sale action remains after cancel"): return
	review.pressed.emit()
	await get_tree().process_frame
	dialog=app.loadout._hub_sale_dialog
	if not check(is_instance_valid(dialog) and dialog.visible,"fresh sale confirmation"): return
	var token: RefCounted=app.loadout._hub_sale_token
	dialog.confirmed.emit()
	if not check(await idle(app) and app._owned() and app.season.cash()==cash+refund and not app.season.build._visit.open and SeasonOwnership._owned(app.season.build._bank.view(),receipt.id).is_empty() and ClubCareer.same(scores(app.season),prior),"one real closed-visit refund; no Shop open"): return
	var after:=pair()
	if not check(after[0]!=before[0] and after[1]==before[0],"sole sale write rotated backup"): return
	app.confirm_dynasty_hub_sale(app.loadout,token)
	if not check(pair()==after and app.season.cash()==cash+refund,"duplicate confirmation inert"): return
	var witness:=FileAccess.open(SOLD,FileAccess.WRITE)
	if not check(witness!=null,"sale witness"): return
	witness.store_string(JSON.stringify({"pair":after,"receipt":receipt,"refund":refund,"scores":prior,"cash":app.season.cash()}))
	witness.close()
	print("DYNASTY_HUB_NATIVE_SALE_PASS ",JSON.stringify({"item":receipt.item,"refund":refund,"cash":app.season.cash(),"scores":prior}))
	get_tree().quit()

func cold_stage(app: Variant) -> void:
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(SOLD))
	if not check(expected is Dictionary,"sale witness exists"): return
	if not await restore_checkpoint(app,expected,2): return
	if not check(not app.season.build._visit.open and SeasonOwnership._owned(app.season.build._bank.view(),expected.receipt.id).is_empty(),"sold receipt absent after cold restore"): return
	print("DYNASTY_HUB_NATIVE_COLD_PASS ",JSON.stringify({"cash":app.season.cash(),"scores":scores(app.season)}))
	get_tree().quit()

# Continue only the previously verified generated sold checkpoint. Each
# paid date pauses with an exact witness until the operator confirms its
# independently verified private backup. No repeated cold load or replay.
func progress_stage(app: Variant) -> void:
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(SOLD))
	if not check(expected is Dictionary,"sold witness exists"): return
	if not await restore_checkpoint(app,expected,2): return
	if not check(SeasonOwnership._owned(app.season.build._bank.view(),expected.receipt.id).is_empty(),"sold gear stays absent"): return
	for index: int in range(2,9):
		if not await round_once(app,index): return
		var path: String="user://qa-hub-round-%d.json"%(index+1)
		var ack: String="user://qa-hub-round-%d.backed"%(index+1)
		if not check(not FileAccess.file_exists(path) and not FileAccess.file_exists(ack),"new progress checkpoint"): return
		var witness:=FileAccess.open(path,FileAccess.WRITE)
		if not check(witness!=null,"paid round witness"):return
		var frozen:=pair()
		witness.store_string(JSON.stringify({"pair":frozen,"scores":scores(app.season),"cash":app.season.cash(),"round":index+1,"receipt":expected.receipt}))
		witness.close()
		var digest:=FileAccess.get_sha256(path)
		print("DYNASTY_HUB_NATIVE_AWAIT_BACKUP ",index+1," ",digest)
		var deadline:=Time.get_ticks_msec()+1200000
		while not FileAccess.file_exists(ack) and Time.get_ticks_msec()<deadline:
			OS.delay_msec(100)
			await get_tree().process_frame
		if not check(FileAccess.get_file_as_string(ack).strip_edges()==digest and pair()==frozen,"exact backup acknowledgement"):return
	print("DYNASTY_HUB_NATIVE_NINE_PAID_PASS ",JSON.stringify({"cash":app.season.cash(),"scores":scores(app.season)}))
	get_tree().quit()

# After nine separately backed dates, finish only the remaining managed
# game(s). The native projector decides whether two or additional CPU
# matches remain and whether the club reached a semifinal/final.
func terminal_date(app: Variant,label: String) -> bool:
	var prior:=scores(app.season)
	var prior_managed: int=app.season.player_results.size()
	var cash_before: int=app.season.cash()
	var index: int=app.season.round_index
	if not await managed_held_once(app,index): return false
	var human: Array=app.season.physical.pending.human.duplicate(true)
	var fixture_id: int=int(human[0])
	for i: int in range(7):
		if app.season.physical.pending.is_empty(): break
		var before_count: int=app.season.physical.pending.reports.size()
		app.resume_round()
		if not check(await idle(app),"native postseason resume completed"): return false
		if not app.season.physical.pending.is_empty():
			if not check(app.season.physical.pending.reports.size()==before_count+1 and app.season.cash()==cash_before,"single CPU result, payout still held"): return false
			print("DYNASTY_HUB_NATIVE_TERMINAL_CPU ",label," ",before_count+1)
	if not check(app._owned() and app.season.physical.pending.is_empty() and app.season.round_index==10 and app.season.cash()>cash_before and app.season.player_results.size()==prior_managed+1 and ClubCareer.same(scores(app.season).slice(0,prior.size()),prior),"single terminal-date settlement and preserved earlier results"): return false
	var matched: bool=false
	for row: Array in scores(app.season):
		if int(row[0])==fixture_id: matched=ClubCareer.same(row.slice(1,3),human.slice(1,3))
	if not check(matched,"exact managed postseason score settled"): return false
	var phase: int=app.season.phase
	if not check(phase in [SeasonState.Phase.SEMIFINAL,SeasonState.Phase.FINAL,SeasonState.Phase.COMPLETE] and (phase!=SeasonState.Phase.COMPLETE or app.season.results.size()==33),"actual postseason destination"): return false
	var paid:=pair()
	app.resume_round()
	return check(pair()==paid,"repeat terminal payout inert")

func terminal_backup_pause(app: Variant,label: String) -> bool:
	var path: String="user://qa-hub-%s.json"%label
	var ack: String="user://qa-hub-%s.backed"%label
	if not check(not FileAccess.file_exists(path) and not FileAccess.file_exists(ack),"new terminal checkpoint"): return false
	var witness:=FileAccess.open(path,FileAccess.WRITE)
	if not check(witness!=null,"terminal witness"): return false
	var frozen:=pair()
	witness.store_string(JSON.stringify({"pair":frozen,"scores":scores(app.season),"cash":app.season.cash(),"round":app.season.round_index,"phase":app.season.phase,"champion":app.season.champion}))
	witness.close()
	var digest:=FileAccess.get_sha256(path)
	print("DYNASTY_HUB_NATIVE_TERMINAL_AWAIT_BACKUP ",label," ",digest)
	var deadline:=Time.get_ticks_msec()+1200000
	while not FileAccess.file_exists(ack) and Time.get_ticks_msec()<deadline:
		OS.delay_msec(100)
		await get_tree().process_frame
	return check(FileAccess.get_file_as_string(ack).strip_edges()==digest and pair()==frozen,"exact terminal backup acknowledgement")

func finish_stage(app: Variant,label: String) -> void:
	if not check(label in ["round-9","final-regular","semifinal","final"],"only explicit backed campaign checkpoints"): return
	var path: String="user://qa-hub-%s.json"%label
	var ack: String="user://qa-hub-%s.backed"%label
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(expected is Dictionary and FileAccess.get_file_as_string(ack).strip_edges()==FileAccess.get_sha256(path),"exact backed terminal source witness"): return
	if not await restore_checkpoint(app,expected,9 if label=="round-9" else 10): return
	if label=="round-9":
		if not await terminal_date(app,"final-regular"): return
		if not await terminal_backup_pause(app,"final-regular"): return
	elif not check(app.season.phase==int(expected.phase),"same persisted postseason phase"): return
	if app.season.phase==SeasonState.Phase.SEMIFINAL:
		if not await terminal_date(app,"semifinal"): return
		if not await terminal_backup_pause(app,"semifinal"): return
	if app.season.phase==SeasonState.Phase.FINAL:
		if not await terminal_date(app,"final"): return
		if not await terminal_backup_pause(app,"final"): return
	if not check(app.season.phase==SeasonState.Phase.COMPLETE and app.season.results.size()==33,"all regular and postseason results paid"): return
	print("DYNASTY_HUB_NATIVE_TERMINAL_PAID_PASS ",JSON.stringify({"cash":app.season.cash(),"scores":scores(app.season),"champion":app.season.champion}))
	get_tree().quit()

# Actual player-facing lifecycle boundaries on the generated campaign.
# Each durable operation is privately verified before taking the next one.
func lifecycle_witness(app: Variant,label: String) -> bool:
	var path: String="user://qa-hub-%s.json"%label
	var ack: String="user://qa-hub-%s.backed"%label
	if not check(not FileAccess.file_exists(path) and not FileAccess.file_exists(ack),"new lifecycle checkpoint"): return false
	var witness:=FileAccess.open(path,FileAccess.WRITE)
	if not check(witness!=null,"lifecycle witness"): return false
	var owner: RefCounted=app.career_owner
	var frozen:=pair()
	var roster: Array=[]
	for team: Dictionary in app.season.teams: roster.append(Array(team.roster))
	witness.store_string(JSON.stringify({"pair":frozen,"scores":scores(app.season),"cash":app.season.cash(),"round":app.season.round_index,
		"phase":app.season.phase,"ordinal":owner.ordinal,"status":owner.status,"credits":owner.common.aggregate.currency,
		"balance":Store.Owner.WorkshopPurchase.available_balance(owner) if owner.status=="closed" else -1,"picks":app.season.picks,"rosters":roster,
		"chair":owner.workshop_chair_purchase,"layout":owner.workshop_draft,"applied":owner.workshop_applied}))
	witness.close()
	var digest:=FileAccess.get_sha256(path)
	print("DYNASTY_HUB_NATIVE_LIFECYCLE_AWAIT_BACKUP ",label," ",digest)
	var deadline:=Time.get_ticks_msec()+1200000
	while not FileAccess.file_exists(ack) and Time.get_ticks_msec()<deadline:
		OS.delay_msec(100)
		await get_tree().process_frame
	return check(FileAccess.get_file_as_string(ack).strip_edges()==digest and pair()==frozen,"exact lifecycle backup acknowledgement")

func advance_stage(app: Variant,label: String) -> void:
	if not check(label in ["final-regular","semifinal","final","closed","chair","layout","applied","proposal","next"],"known backed lifecycle checkpoint"): return
	var path: String="user://qa-hub-%s.json"%label
	var ack: String="user://qa-hub-%s.backed"%label
	var expected: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(expected is Dictionary and FileAccess.get_file_as_string(ack).strip_edges()==FileAccess.get_sha256(path),"backed lifecycle witness"):return
	if label=="next":
		if not check(expected.get("pair",[])==pair(),"exact carried pair"):return
		var continue_button:=button(app,"CONTINUE SAVED CAREER")
		if not check(continue_button!=null,"normal cold carried Continue"):return
		continue_button.pressed.emit()
		if not check(await idle(app) and app._owned() and pair()==expected.pair and app.career_owner.active=="dynasty" and app.career_owner.ordinal==2 and app.career_owner.status=="active" and app.season.round_index==0 and app.season.cash()==0 and app.season.results.is_empty() and ClubCareer.same(app.season.picks,expected.picks) and ClubCareer.same(app.career_owner.workshop_applied,expected.applied),"exact carried cold state"):return
		var cold_rosters: Array=[]
		for team: Dictionary in app.season.teams: cold_rosters.append(Array(team.roster))
		if not check(ClubCareer.same(cold_rosters,expected.rosters) and ClubCareer.same(app.season.home_property,expected.applied.snapshot),"cold carried rosters and actual home property"):return
		print("DYNASTY_HUB_NATIVE_CARRY_COLD_PASS")
		get_tree().quit()
		return
	if not await restore_checkpoint(app,expected,10):return
	if not check(app.season.phase==SeasonState.Phase.COMPLETE and app.season.results.size()==33,"paid complete campaign"):return
	var history:=scores(app.season)
	if app.career_owner.status=="active":
		var old_credits: int=app.career_owner.common.aggregate.currency
		var old_pair:=pair()
		var close_button:=button(app,"CLOSE COMPLETED SEASON")
		if not check(close_button!=null,"actual close completed season button"):return
		close_button.pressed.emit()
		await get_tree().process_frame
		if not check(app._lifecycle_dialog.visible,"actual close confirmation"):return
		app._lifecycle_dialog.canceled.emit()
		await get_tree().process_frame
		if not check(pair()==old_pair and app.career_owner.status=="active","cancel close unchanged"):return
		close_button=button(app,"CLOSE COMPLETED SEASON")
		if not check(close_button!=null,"second close review"):return
		close_button.pressed.emit()
		await get_tree().process_frame
		if not check(app._lifecycle_dialog.visible,"second close confirmation"):return
		app._lifecycle_dialog.confirmed.emit()
		if not check(await idle(app) and app._owned() and app.career_owner.status=="closed" and app.career_owner.ledger.closed==1 and ClubCareer.same(scores(app.season),history),"actual closed first season"):return
		var award: int=int(app.career_owner.last_close.receipt.total)
		if not check(award>0 and app.career_owner.common.aggregate.currency==old_credits+award and app.career_owner.ledger.currency==award,"exact once-only career award"):return
		var closed_pair:=pair()
		app.close_current("complete")
		if not check(pair()==closed_pair,"repeat close inert"):return
		if not await lifecycle_witness(app,"closed"):return
	var owner: RefCounted=app.career_owner
	if not check(owner.status=="closed","verified closed owner"):return
	if owner.workshop_chair_purchase.is_empty():
		var price: int=Store.Owner.WorkshopPurchase.PRICE
		var balance: int=Store.Owner.WorkshopPurchase.available_balance(owner)
		var saved:=pair()
		var buy:=button(app,"BUY EXTRA BACKSTOP CHAIR · %d CLUB BUCKS"%price)
		if not check(balance>=price and buy!=null,"earned funded chair visible"):return
		buy.pressed.emit()
		await get_tree().process_frame
		if not check(is_instance_valid(app._chair_dialog) and app._chair_dialog.visible,"chair confirmation"):return
		app._chair_dialog.canceled.emit()
		await get_tree().process_frame
		if not check(pair()==saved and owner.workshop_chair_purchase.is_empty(),"chair cancel unchanged"):return
		buy=button(app,"BUY EXTRA BACKSTOP CHAIR · %d CLUB BUCKS"%price)
		if not check(buy!=null,"second chair review"):return
		buy.pressed.emit()
		await get_tree().process_frame
		if not check(app._chair_dialog.visible,"second chair confirmation"):return
		app._chair_dialog.confirmed.emit()
		if not check(await idle(app) and app._owned() and not app.career_owner.workshop_chair_purchase.is_empty() and Store.Owner.WorkshopPurchase.available_balance(app.career_owner)==balance-price and ClubCareer.same(scores(app.season),history),"one funded chair purchase"):return
		var purchased:=pair()
		app.buy_workshop_chair()
		if not check(pair()==purchased,"repeat chair purchase inert"):return
		if not await lifecycle_witness(app,"chair"):return
	if app.career_owner.workshop_draft.get("version")!=2:
		var layout_button:=button(app,"SAVE PURCHASED CHAIR DRAFT")
		if not check(layout_button!=null,"actual purchased layout button"):return
		layout_button.pressed.emit()
		if not check(await idle(app) and app._owned() and app.career_owner.workshop_draft.get("version")==2 and ClubCareer.same(scores(app.season),history),"paid chair layout saved"):return
		if not await lifecycle_witness(app,"layout"):return
	if app.career_owner.workshop_applied.is_empty():
		var apply_button:=button(app,"APPLY PURCHASED CHAIR FOR NEXT SEASON")
		if not check(apply_button!=null,"actual apply layout button"):return
		apply_button.pressed.emit()
		if not check(await idle(app) and app._owned() and not app.career_owner.workshop_applied.is_empty() and ClubCareer.same(scores(app.season),history),"actual layout applied without changing past scores"):return
		if not await lifecycle_witness(app,"applied"):return
	if app.career_owner.proposal.is_empty():
		var prepare:=button(app,"PREPARE NEXT SEASON")
		if not check(prepare!=null,"actual next-season preview button"):return
		prepare.pressed.emit()
		if not check(await idle(app) and app._owned() and app.career_owner.next_preview().size()==6,"six carried rosters previewed"):return
		if not await lifecycle_witness(app,"proposal"):return
	var prior_rosters: Array=[]
	for team: Dictionary in app.season.teams: prior_rosters.append(Array(team.roster))
	var prior_picks: Array=app.season.picks.duplicate()
	var prior_credits: int=app.career_owner.common.aggregate.currency
	var prior_applied: Dictionary=app.career_owner.workshop_applied.duplicate(true)
	var next_button:=button(app,"START NEXT SEASON…")
	if not check(next_button!=null,"actual Start Next Season button"):return
	next_button.pressed.emit()
	await get_tree().process_frame
	if not check(app._lifecycle_dialog.visible,"rollover confirmation"):return
	var pending_pair:=pair()
	app._lifecycle_dialog.canceled.emit()
	await get_tree().process_frame
	if not check(pair()==pending_pair and app.career_owner.ordinal==1,"cancel next unchanged"):return
	next_button=button(app,"START NEXT SEASON…")
	if not check(next_button!=null,"second next review"):return
	next_button.pressed.emit()
	await get_tree().process_frame
	if not check(app._lifecycle_dialog.visible,"second next confirmation"):return
	app._lifecycle_dialog.confirmed.emit()
	if not check(await idle(app) and app._owned() and app.career_owner.ordinal==2 and app.career_owner.status=="active" and app.season.round_index==0 and app.season.cash()==0 and app.season.results.is_empty() and ClubCareer.same(app.season.picks,prior_picks) and app.career_owner.common.aggregate.currency==prior_credits and ClubCareer.same(app.career_owner.workshop_applied,prior_applied),"next season carried earned rights and zero seasonal cash"):return
	var next_rosters: Array=[]
	for team: Dictionary in app.season.teams: next_rosters.append(Array(team.roster))
	if not check(ClubCareer.same(prior_rosters,next_rosters) and ClubCareer.same(app.season.home_property,prior_applied.snapshot),"all six rosters and applied home property carried"):return
	if not await lifecycle_witness(app,"next"):return
	print("DYNASTY_HUB_NATIVE_CARRY_PASS")
	get_tree().quit()

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if not check(OS.get_environment("WIFFALTRO_DYNASTY_ENGINEERING")=="1" and OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and not Store.LeagueAdmission.starter_feature() and FileAccess.get_file_as_string(MARKER)=="generated disposable hub QA\n" and not FileAccess.file_exists(Store.INSTALLED_PATH),"private synthetic development profile"): return
	var app: Variant=App.new()
	add_child(app)
	await get_tree().process_frame
	if not check(app.DYNASTY_HUB_SALE_ENABLED,"candidate enabled only in isolated source"): return
	var mode: PackedStringArray=OS.get_cmdline_user_args()
	if mode==PackedStringArray(["second"]):
		await second_stage(app)
		return
	if mode==PackedStringArray(["sale"]):
		await sale_stage(app)
		return
	if mode==PackedStringArray(["cold"]):
		await cold_stage(app)
		return
	if mode==PackedStringArray(["progress"]):
		await progress_stage(app)
		return
	if mode.size()==2 and mode[0]=="finish":
		await finish_stage(app,mode[1])
		return
	if mode.size()==2 and mode[0]=="advance":
		await advance_stage(app,mode[1])
		return
	if not check(mode.is_empty() and not Store.occupied(),"fresh candidate"): return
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
