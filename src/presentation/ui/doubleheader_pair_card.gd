extends RefCounted
## Read-only pair projection of a season already admitted by the Career owner.
## It never runs a match, restores a build, adds rewards, or opens a save.

static func from_season(season: SeasonState, state: String, credits: int, ordinal: int) -> Dictionary:
	if season==null or season.physical==null or season.build==null or season.teams.size()!=6 \
			or not LeagueRules.doubleheader(season.league_rules) or season.picks.size()!=4 \
			or state not in ["doubleheader_draft","doubleheader_held","doubleheader_paid"]: return {}
	var round_index: int=season.round_index
	var displayed: int=round_index-1 if state=="doubleheader_paid" else round_index
	if displayed<0 or displayed>=10: return {}
	var pair: int=floori(displayed/2.0)
	var legs: Array=[]
	var pending: Dictionary=season.physical.pending
	var held_round: bool=state=="doubleheader_held"
	for leg: int in range(2):
		var index: int=pair*2+leg
		var matches: Array=[]
		for f: Dictionary in season.schedule:
			if int(f.round)!=index: continue
			var id: int=int(f.id)
			var managed: bool=0 in [int(f.away),int(f.home)]
			var score: Array=[]
			var status: String="UPCOMING"
			for row: Dictionary in season.results:
				if int(row.id)==id:
					if int(row.away)!=int(f.away) or int(row.home)!=int(f.home): return {}
					score=[int(row.away_runs),int(row.home_runs)]
					status="PAID"
					break
			if held_round and index==round_index and score.is_empty():
				var human: Array=pending.get("human",[])
				if managed and human.size()>=3 and int(human[0])==id:
					score=[int(human[1]),int(human[2])]
				elif not managed:
					for report: Dictionary in pending.get("reports",[]):
						if int(report.get("fixture",-1))==id:
							var physical: Dictionary=report.get("report",{}).get("physical",{})
							if physical.has("away_runs") and physical.has("home_runs"):
								score=[int(physical.away_runs),int(physical.home_runs)]
							break
				if not score.is_empty(): status="SAVED · UNPAID"
			matches.append({"id":id,"managed":managed,"away":str(season.teams[int(f.away)].name),
				"home":str(season.teams[int(f.home)].name),"score":score,"status":status})
		if matches.size()!=3: return {}
		legs.append({"name":"GAME %d"%(leg+1),"matches":matches})
	var carry: Array=[]
	var carry_ready: bool=false
	if round_index<10 and round_index%2==1:
		var next: Dictionary=season.pending_fixture()
		if not next.is_empty():
			# Installed Careers store successor_reward envelopes; the legacy
			# helper reads a different journal. Use the same exact paid-workload
			# adapter that validates this build at match start, never a guess.
			var successor: bool=season.build.get_script()==load("res://src/gameplay/season/successor_league_general_v2/build.gd")
			var exact: Dictionary=load("res://src/gameplay/season/successor_league_general_v2/doubleheader_build.gd").pair_for(season.build,int(next.id)) if successor else SeasonDoubleheaderBuild.pair_for(season.build,int(next.id))
			if not exact.is_empty():
				carry_ready=true
				for id: String in season.teams[0].roster:
					var player: PlayerDefinition=season.player_definition(id)
					if player==null: return {}
					carry.append({"id":id,"name":player.display_name,"load":float(exact.debt.get(id,0.0))})
	return {"pair":pair+1,"round":round_index,"state":state,"ordinal":ordinal,"cash":season.cash(),
		"credits":credits,"legs":legs,"carry_ready":carry_ready,"carry":carry}

static func _label(parent: Node, text: String, size: int, color: Color, node_name: String="") -> Label:
	var label:=Label.new()
	if not node_name.is_empty(): label.name=node_name
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

static func mount(parent: Node, card: Dictionary) -> PanelContainer:
	var panel:=PanelContainer.new()
	panel.name="DoubleheaderPairCard"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",ClubhouseTheme.surface(true,12))
	parent.add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	_label(body,"CAREER SEASON %d  ·  PAIR %d / 5"%[card.ordinal,card.pair],20,ClubhouseTheme.GOLD,"PairHeading")
	var wallet:=HBoxContainer.new()
	wallet.add_theme_constant_override("separation",12)
	body.add_child(wallet)
	_label(wallet,"SEASON CASH  %d"%int(card.cash),20,ClubhouseTheme.GREEN,"SeasonCash")
	_label(wallet,"CLUB CREDITS  %d"%int(card.credits),20,ClubhouseTheme.PAPER,"ClubCredits")
	var grid:=GridContainer.new()
	grid.name="PairLegs"
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	body.add_child(grid)
	var layout:=func()->void: grid.columns=2 if grid.size.x>=880 else 1
	grid.resized.connect(layout)
	layout.call()
	for leg: Dictionary in card.legs:
		var sheet:=PanelContainer.new()
		sheet.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var paper:=ClubhouseTheme.surface(false,10)
		paper.bg_color=ClubhouseTheme.PAPER
		paper.border_color=ClubhouseTheme.GOLD
		paper.border_width_top=4
		sheet.add_theme_stylebox_override("panel",paper)
		grid.add_child(sheet)
		var rows:=VBoxContainer.new()
		rows.add_theme_constant_override("separation",5)
		sheet.add_child(rows)
		_label(rows,leg.name,22,ClubhouseTheme.INK)
		for row: Dictionary in leg.matches:
			var block:=VBoxContainer.new()
			block.set_meta("fixture",row.id)
			rows.add_child(block)
			_label(block,("YOUR CLUB" if row.managed else "CPU")+"  ·  "+row.status,14,ClubhouseTheme.INK)
			_label(block,row.away+"  @  "+row.home,18 if row.managed else 14,ClubhouseTheme.INK)
			var score: String="%d – %d"%[row.score[0],row.score[1]] if not row.score.is_empty() else "—  –  —"
			_label(block,score,36 if row.managed else 20,ClubhouseTheme.INK,"Score")
	if card.carry_ready:
		_label(body,"GAME 2  ·  VERIFIED CARRY WORKLOAD (NOT PITCH COUNT)",16,ClubhouseTheme.GOLD,"CarryHeading")
		for row: Dictionary in card.carry:
			var load_label:=_label(body,"%s  ·  %.1f workload units"%[row.name,row.load],16,ClubhouseTheme.PAPER)
			load_label.set_meta("player_id",row.id)
	elif card.state=="doubleheader_paid" and card.round%2==0 and card.round<10:
		_label(body,"NEXT PAIR STARTS WITH FRESH PITCHING WORKLOAD",16,ClubhouseTheme.MUTED,"CarryHeading")
	return panel
