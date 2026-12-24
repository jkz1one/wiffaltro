extends RefCounted
## Read-only view data and clubhouse scorecard. No game/Shop command or save writes.

static func from_season(draft: SeasonState,paid: bool) -> Dictionary:
	if draft==null or draft.physical==null or draft.build==null or draft.build._bank==null \
			or draft.league_rules.get("league")!="scramble": return {}
	var row: Dictionary={}
	if paid:
		if draft.player_results.is_empty(): return {}
		row=draft.player_results.back()
	else:
		var human: Array=draft.physical.pending.get("human",[])
		if human.size()!=13 or not SeasonOwnership._whole(human[0],0,32): return {}
		row=SeasonVenues.fixture_for_id(draft,int(human[0]))
		if row.is_empty(): return {}
		row["away_runs"]=human[1]
		row["home_runs"]=human[2]
	if not SeasonOwnership._whole(row.get("id"),0,32) \
			or not SeasonOwnership._whole(row.get("away"),0,5) or not SeasonOwnership._whole(row.get("home"),0,5) \
			or not SeasonOwnership._whole(row.get("away_runs"),0,9999) or not SeasonOwnership._whole(row.get("home_runs"),0,9999): return {}
	var away: int=int(row.away)
	var home: int=int(row.home)
	var id: int=int(row.id)
	if away==home or 0 not in [away,home] or draft.teams.size()!=6 or row.away_runs==row.home_runs: return {}
	var won: bool=int(SeasonState._winner(row))==0
	var result: Dictionary={"game":id,"label":"FINAL" if id==32 else ("SEMIFINAL" if id>=30 else "ROUND %d"%(int(row.get("round",0))+1)),"won":won,
		"away":str(draft.teams[away].get("name",SeasonState.TEAM_NAMES[away])),
		"home":str(draft.teams[home].get("name",SeasonState.TEAM_NAMES[home])),
		"away_runs":int(row.away_runs),"home_runs":int(row.home_runs),"paid":paid,"cash":draft.cash()}
	if paid:
		# A displayed payout is the base game income from the actual settled bank
		# journal entry. Never infer income from today's balance (which may have
		# already changed in Shop); separate sponsor income is not included here.
		var bank: SeasonOwnership=draft.build._bank
		if bank.view().rewards.get(str(id))!=won: return {}
		var found: Array=bank._events.filter(func(event: Dictionary) -> bool:
			return event.get("op")=="reward" and event.get("game")==id and event.get("win")==won)
		if found.size()!=1: return {}
		var income:=LeagueRules.game_income(draft.league_rules,won,found[0].get("own_runs"),found[0].get("opponent_runs"))
		if income<0: return {}
		result["game_income"]=income
	return result

static func _text(parent: Node, text: String, size: int, node_name: String, centered: bool=false) -> Label:
	var label:=Label.new()
	label.name=node_name
	label.text=text
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",ClubhouseTheme.INK)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if centered: label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

static func mount(parent: Node,card: Dictionary) -> PanelContainer:
	var panel:=PanelContainer.new()
	panel.name="ScrambleScorecard"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var paper:=ClubhouseTheme.surface(false,12)
	paper.bg_color=ClubhouseTheme.PAPER
	paper.border_color=ClubhouseTheme.GOLD
	paper.border_width_top=4
	panel.add_theme_stylebox_override("panel",paper)
	parent.add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",4)
	panel.add_child(body)
	_text(body,str(card.label)+"  ·  CLUB "+("WIN" if card.won else "LOSS"),16,"GameLabel")
	var columns:=HBoxContainer.new()
	columns.add_theme_constant_override("separation",14)
	body.add_child(columns)
	for side: String in ["away","home"]:
		var col:=VBoxContainer.new()
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio=1.0
		col.add_theme_constant_override("separation",0)
		columns.add_child(col)
		_text(col,side.to_upper(),14,side.capitalize()+"Heading",true)
		_text(col,card[side],18,side.capitalize()+"Club",true)
		_text(col,str(card[side+"_runs"]),42,side.capitalize()+"Score",true)
	var status: String=(("ROUND" if int(card.game)<30 else str(card.label))+" PAID  ·  RESULTS SAVED") if card.paid else "GAME SAVED  ·  PAYOUT PENDING"
	_text(body,status,18,"PaymentStatus")
	var budget: String="SEASON CASH  %d"%int(card.cash)
	if card.paid and card.has("game_income"):
		budget="GAME PAYOUT  +%d  ·  "%int(card.game_income)+budget
	_text(body,budget,16,"CashReceipt")
	return panel
