extends Node
## Starter-player HUD wrapper on a real disposable Forward lab.
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const V7=preload("res://src/gameplay/season/successor_league_general_v2/match_adapter.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
var failures:=0
func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("PLAYER_HUD_FAIL ",label)
func _ready() -> void: call_deferred("exercise")
func exercise() -> void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","same gameplay fingerprint")
	var ids:=SeasonPlayerCatalog.ids()
	var away: Array[PlayerDefinition]=[]
	var home: Array[PlayerDefinition]=[]
	for index in range(8):
		var p: PlayerDefinition=V7.from_profile(SeasonPlayerCatalog.profile(ids[index]),7)
		if p==null: need(false,"actual profile");get_tree().quit(1);return
		if index<4:away.append(p)
		else:home.append(p)
	var state:=MatchState.create(TeamMatchState.create("Visiting Rivets",away),TeamMatchState.create("Home Club",home))
	var lab:=PitchBatLab.new()
	lab._configured_match=state
	lab._player_home=true
	lab._managed_match=true
	add_child(lab)
	PitchBatLabFeelSupport.skip_match_presentation(lab)
	var wrapper:=App.StarterMatchControls.new()
	wrapper.install(lab)
	await get_tree().process_frame
	var score: MatchScorebug=lab._scorebug
	need(score.size==MatchScorebug.PANEL_SIZE and score._away_name.text=="Visiting Rivets"
		and score._home_name.text=="Home Club","scoreboard exact native values and footprint")
	need(score._home_score.get_theme_color("font_color")==ClubhouseTheme.GOLD
		and score._away_name.text_overrun_behavior==TextServer.OVERRUN_TRIM_ELLIPSIS,
		"strong score and bounded team labels")
	need(wrapper._help.mouse_filter==Control.MOUSE_FILTER_IGNORE and "PITCH" in wrapper._help.text,"contextual pitch help")
	need(lab._pitch_picker.visible and lab._pitch_picker._buttons[0].text.contains(home[0].starting_pitches[0].display_name),
		"actual selected recipe remains available")
	for size: Vector2i in [Vector2i(1280,720),Vector2i(700,400)]:
		get_tree().root.size=size
		await get_tree().process_frame
		for anchor in range(3):
			lab._hud_anchor_index=anchor
			PitchBatLabPresentation.apply_hud_anchor(lab)
			lab._status_label.text="CALLED STRIKE · 42 MPH"
			PitchBatLabPresentation.refresh_event(lab)
			wrapper._refresh_player_hud(lab)
			need(lab._event_panel.position==score.position+Vector2(0,MatchScorebug.PANEL_SIZE.y+2)
				and wrapper._routine_on,"routine call follows movable scorebox")
			var visible_rect: Rect2=lab.get_viewport().get_visible_rect()
			need(visible_rect.encloses(score.get_global_rect()),"scorebox in viewport")
			need(visible_rect.encloses(lab._event_panel.get_global_rect()),"routine call inside viewport")
			lab._status_label.text="OUT"
			PitchBatLabPresentation.refresh_event(lab)
			wrapper._refresh_player_hud(lab)
			need(not wrapper._routine_on,"dramatic event keeps unboxed presentation")
	var press:=InputEventAction.new()
	press.action=&"pitch_release";press.pressed=true
	lab._unhandled_input(press)
	need(lab._release_controller.active,"normal windup input")
	await get_tree().create_timer(0.18).timeout
	var release:=InputEventAction.new()
	release.action=&"pitch_release";release.pressed=false
	lab._unhandled_input(release)
	need(lab._throw_number>0 and lab._pitch_actor.running,"actual pitch launch")
	need(lab._match_state==state and lab._scorebug._home_score.text==str(state.home_team.runs),"HUD unaffected actual scoring state")
	# Presentation-only batting role witness, not a simulated game outcome.
	state.top_half=false
	wrapper._refresh_player_hud(lab)
	need("BAT" in wrapper._help.text and "T Timeout" in wrapper._help.text,"short batting help")
	lab.queue_free();await get_tree().process_frame
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed career save")
	print("PLAYER_HUD_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
