extends RefCounted
## Presentation only. Receipt data comes from a closed, admitted owner or
## installed Dynasty view. No award is computed or committed here.

static func from_owner(owner: Variant,season: SeasonState) -> Dictionary:
	if owner==null or season==null or owner.lifecycle_status()!="closed": return {}
	var reason: String=owner.lifecycle_reason()
	var record: Dictionary=owner.ordinary_state.get("last_close",{}) if owner.active=="ordinary" else owner.last_close
	var ordinal: int=owner.current_ordinal()
	if record.get("ordinal")!=ordinal or record.get("reason")!=reason: return {}
	var league: String="dynasty" if owner.active=="dynasty" else str(season.league_rules.get("league","standard"))
	var tier: int=int(season.league_rules.get("tier",0))
	var title: String=league.to_upper()+" "+("BASE" if tier==0 else "D%d"%tier)+" · SEASON %d"%ordinal
	var credits: Variant=owner.common.get("aggregate",{}).get("currency")
	if reason=="abandon":
		return view(title,"abandoned",season.cash(),credits)
	if reason!="complete": return {}
	var receipt: Dictionary=record.get("receipt",{})
	if owner.active=="dynasty":
		# Local Dynasty and shared Career folds are distinct. Do not report
		# the most recent unrelated session's award as this season's credit.
		var fold: Dictionary=owner.common.get("last_fold",{})
		if fold.get("id")!=record.get("id") or fold.get("side")!="dynasty" or fold.get("ordinal")!=ordinal: return {}
		receipt=fold.get("receipt",{})
	return view(title,"banked",season.cash(),credits,receipt)

static func from_dynasty(draft: Dictionary) -> Dictionary:
	if draft.get("state")!="dynasty_regular_done": return {}
	var title: String="DYNASTY · SEASON %d"%int(draft.get("ordinal",1))
	if draft.get("dynasty_closed",false):
		return view(title,"banked",draft.get("cash"),draft.get("credits"),draft.get("completion",{}))
	if draft.get("close_available",false):
		return view(title,"pending",draft.get("cash"),draft.get("credits"))
	return {}

static func view(title: String,state: String,cash: Variant,credits: Variant,receipt: Dictionary={}) -> Dictionary:
	if title.is_empty() or state not in ["banked","pending","abandoned"] \
			or not SeasonOwnership._whole(cash,0,1000000000) or not SeasonOwnership._whole(credits,0,1000000000): return {}
	var result: Dictionary={"title":title,"state":state,"cash":int(cash),"credits":int(credits)}
	if state=="banked":
		if not SeasonOwnership._whole(receipt.get("total"),0,1000000000) or receipt.get("finish") not in ["missed","semifinal","runner_up","champion"]: return {}
		result.receipt=receipt.duplicate(true)
	elif not receipt.is_empty():
		return {}
	return result

static func _label(parent: Node,text: String,size: int,node_name: String="") -> Label:
	var label:=Label.new()
	if not node_name.is_empty(): label.name=node_name
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",ClubhouseTheme.INK)
	label.add_theme_font_size_override("font_size",size)
	parent.add_child(label)
	return label

static func _number(parent: Node,heading: String,value: String,node_name: String) -> void:
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",2)
	parent.add_child(box)
	_label(box,heading,14)
	_label(box,value,38,node_name)

static func mount(parent: Node,card: Dictionary) -> PanelContainer:
	var panel:=PanelContainer.new()
	panel.name="SeasonCloseCard"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style:=ClubhouseTheme.surface(false,14)
	style.bg_color=ClubhouseTheme.PAPER
	style.border_color=ClubhouseTheme.GOLD
	style.border_width_top=4
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var body:=VBoxContainer.new();body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	_label(body,card.title,18)
	var status: String="RESULTS SAVED · CLOSE NOT BANKED"
	if card.state=="banked":
		status="SEASON CLOSED · "+{"missed":"MISSED PLAYOFFS","semifinal":"SEMIFINAL EXIT","runner_up":"RUNNER-UP","champion":"CHAMPIONS"}[card.receipt.finish]
	elif card.state=="abandoned": status="SEASON ABANDONED · NO COMPLETION PAYOUT"
	_label(body,status,20,"CloseStatus")
	if card.state=="banked":
		_label(body,"+%d CLUB CREDITS BANKED"%int(card.receipt.total),36,"CloseAward")
		var r: Dictionary=card.receipt
		if SeasonOwnership._whole(r.get("finish_award"),0,1000000000) and SeasonOwnership._whole(r.get("record_bonus"),0,1000000000) and SeasonOwnership._whole(r.get("first_bonus"),0,1000000000) and int(r.finish_award+r.record_bonus+r.first_bonus)==int(r.total):
			_label(body,"Finish %d  ·  Record %d  ·  First title %d"%[int(r.finish_award),int(r.record_bonus),int(r.first_bonus)],16,"AwardBreakdown")
	var wallet:=HBoxContainer.new();wallet.add_theme_constant_override("separation",16)
	body.add_child(wallet)
	_number(wallet,"SEASON CASH",str(card.cash),"CloseCash")
	_number(wallet,"BANKED CLUB CREDITS",str(card.credits),"CloseCredits")
	return panel
