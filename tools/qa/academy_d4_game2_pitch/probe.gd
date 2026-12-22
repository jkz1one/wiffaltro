extends Node
# Read-only generated Academy D4 Game 2; one target pitch, no Career write.
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Style=preload("res://src/gameplay/pitching/successor_v7/pitch_style_materializer.gd")
const SHA="f4717609dd61cfe855501dd8b471e967e80aac6326b8592ce9f96ea0f9863e55"
const PLAYER="player.casey_rivers"
const PITCH="pitch.overhand_four_seam"

func _fail(label: String) -> void:
	printerr("ACADEMY_D4_GAME2_PITCH_FAIL ",label)
	get_tree().quit(3)

func safe() -> bool:
	return OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and OS.get_user_data_dir().contains("/academy-d4-live-after-shop/flight/") \
		and not FileAccess.file_exists(Store.PATH) and not FileAccess.file_exists(Store.PATH+".bak") \
		and not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak")

func scales(source: Variant) -> Array:
	return [source.mastery_movement_scale,source.mastery_late_bias,source.mastery_noise_scale]

func near(a: Array,b: Array) -> bool:
	for i: int in range(3):
		if not is_equal_approx(float(a[i]),float(b[i])): return false
	return true

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	if not safe() or args.size()!=1 or FileAccess.get_sha256(args[0])!=SHA:
		_fail("exact isolated input")
		return
	var replay:=Store._replay_academy_d2_progress(JSON.parse_string(FileAccess.get_file_as_string(args[0])))
	var s: SeasonState=replay.get("session")
	if not replay.get("paid",false) or s==null or s.results.size()!=3 or s.cash()!=6 or s.pending_fixture().get("id")!=3:
		_fail("exact paid journal rejected")
		return
	var fixture: Dictionary=s.pending_fixture()
	var m: MatchState=s.preview_academy_d2_regular()
	var field: FieldDefinition=Store.Adapter.OrdinaryRuntime.field_for_fixture(fixture,s)
	if m==null or field==null:
		_fail("normal authored match not available")
		return
	var home: bool=fixture.home==0
	var team: TeamMatchState=m.home_team if home else m.away_team
	var player: PlayerDefinition
	var index: int=-1
	for i: int in team.roster.size():
		if String(team.roster[i].definition.id)==PLAYER:
			player=team.roster[i].definition
			index=i
	var recipe: PitchDefinition
	if player!=null:
		for candidate: PitchDefinition in player.starting_pitches:
			if String(candidate.id)==PITCH: recipe=candidate
	if recipe==null or recipe.mastery_level!=2:
		_fail("the purchased pitch was absent or not Level 2 in the Game 2 roster")
		return
	var baseline: PitchDefinition=Style.materialize(PITCH,1,int(player.pitching_style))
	if baseline==null or near(scales(baseline),scales(recipe)):
		_fail("expected actual difference from the authored Level 1 recipe")
		return
	print("ACADEMY_D4_GAME2_ROSTER ",JSON.stringify({"fixture":fixture.id,"cash":s.cash(),"scores":s.results.size(),"level":recipe.mastery_level,"starter":team.current_pitcher().definition.id}))
	# Engineer-only gameplay fixture: use the same PitchBatLab setup as
	# native match presentation, without the private Career owner route.
	if !m.stadium.is_empty() or field.id not in [PitchBatLab.FIELD_ID,SeasonState.AWAY_FIELD_ID]:
		_fail("unsupported stadium for detached Game 2 flight")
		return
	var lab:=PitchBatLab.new()
	lab._configured_match=m
	lab._field_id=field.id
	lab._player_home=home
	lab._managed_match=true
	add_child(lab)
	if not is_instance_valid(lab) or lab._match_state!=m:
		_fail("detached gameplay scene configuration")
		return
	for frame: int in range(1800):
		if not lab._match_presentation_director.blocks_gameplay(): break
		await get_tree().physics_frame
	if lab._match_presentation_director.blocks_gameplay():
		_fail("intro did not release")
		return
	lab._automation=MatchAutomation.new()
	lab._automation.seed=s.season_seed
	lab._automation.presentation_enabled=true
	lab._automation.begin(lab)
	var start:=Time.get_ticks_msec()
	var changed: bool=team.pitcher_index==index
	for frame: int in range(16000):
		await get_tree().physics_frame
		if m.phase==MatchState.Phase.GAME_END or Time.get_ticks_msec()-start>95000: break
		if not changed and m.defensive_team()==team and m.can_change_defense():
			MatchLabSupport.select_pitcher(lab,index)
			changed=team.pitcher_index==index
		if lab._automation.releases.is_empty(): continue
		var last: Dictionary=lab._automation.releases.back()
		var ball: PitchFlightActor=lab._pitch_actor
		if last.get("player")!=PLAYER or last.get("recipe")!=PITCH or ball==null or not ball.running \
				or ball.state==null or ball.parameters==null or String(ball.state.pitch_id)!=PITCH or ball.state.elapsed_time<0.02: continue
		var live:=scales(ball.parameters)
		var distance: float=ball.state.position.distance_to(ball.parameters.position)
		if not near(live,scales(recipe)) or near(live,scales(baseline)) or distance<=0.05 or not safe() or FileAccess.get_sha256(args[0])!=SHA:
			_fail("released pitch parameters, motion or save immutability")
			return
		print("ACADEMY_D4_GAME2_LIVE_PITCH_PASS ",JSON.stringify({"fixture":3,"cash":6,"scores":3,"level":2,"distance":distance,"live":live,"control":scales(baseline),"installed":false}))
		get_tree().quit()
		return
	_fail("bounded normal input did not release the target pitch")
