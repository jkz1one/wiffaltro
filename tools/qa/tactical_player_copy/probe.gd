extends Node
## Current Forward match, detached earned-like supplies only; no Career or Store write.
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const V7=preload("res://src/gameplay/season/successor_league_general_v2/match_adapter.gd")
const Copy=preload("res://src/presentation/season/successor_dynasty_owner_v1/player_item_copy.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
var failures:int=0

func need(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr("TACTICAL_PLAYER_COPY_FAIL ",label)

func _ready()->void:
	call_deferred("exercise")

func frames()->void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

func click(button:Button)->void:
	if button==null:
		need(false,"required actual UI control")
		return
	button.pressed.emit()
	await frames()

func choice(controls:MatchTacticalControls,key:String,value:Variant)->Button:
	for child:Node in controls._choices.get_children():
		if child is Button and child.has_meta(key) and child.get_meta(key)==value and not child.disabled:
			return child
	return null

func exercise()->void:
	need(OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and not FileAccess.file_exists(Store.INSTALLED_PATH),"isolated empty Career")
	var ids:=SeasonPlayerCatalog.ids()
	var away:Array[PlayerDefinition]=[]
	var home:Array[PlayerDefinition]=[]
	for index:int in range(8):
		var player:PlayerDefinition=V7.from_profile(SeasonPlayerCatalog.profile(ids[index]),7)
		if player==null:
			need(false,"actual Career profile");get_tree().quit(1);return
		if index<4:away.append(player)
		else:home.append(player)
	var state:=MatchState.create(TeamMatchState.create("Visiting Rivets",away),TeamMatchState.create("Home Club",home))
	var team:TeamMatchState=state.away_team
	team.current_batter().definition.season_sponsors={"E07":true}
	for item:String in ["A10","C03"]:
		team.tactics.held.append({"id":"detached-"+item,"item":item,"paid":SeasonTacticalCatalog.item(item).price,"kind":"held"})
	var before:Array=team.tactics.held.duplicate(true)
	var lab:=PitchBatLab.new()
	lab._configured_match=state
	lab._player_home=false
	lab._managed_match=true
	add_child(lab)
	await frames()
	PitchBatLabFeelSupport.skip_match_presentation(lab)
	lab.set_process(false)
	lab.set_physics_process(false)
	var wrapper:=App.StarterMatchControls.new()
	wrapper.install(lab)
	var controls:MatchTacticalControls=lab.get_node("TacticalControls")
	await frames()
	await click(controls._entry)
	need(controls._dialog.visible and controls._dialog.title=="Tactical supplies" and controls._detail.text.contains("one per at-bat"),"real supplies admission and plain opening instruction")
	var plan:=choice(controls,"tactical_receipt","detached-C03")
	need(plan!=null,"actual selected supply")
	await click(plan)
	need(controls._detail.text.contains(Copy.player_effect_copy("C03")) and controls._dialog.get_ok_button().text=="USE ITEM","exact ordinary supply review")
	await click(controls._dialog.get_cancel_button())
	need(team.tactics.held==before and not team.tactics._combo_used,"Cancel spends nothing")
	await click(controls._entry)
	var combo:=choice(controls,"tactical_combo",&"swing.contact")
	await click(combo)
	var text:String=controls._detail.text
	need(text.contains("once per game") and text.contains("8%") and text.contains("5% slower") and text.contains("65%") and text.contains("6% hit speed") and text.contains("+0.7%") and text.contains("walks and strikeouts") and not text.contains("×1.007") and not text.contains("testing Proposal"),"plain actual combo retains exact modifiers and expiry")
	need(controls._dialog.get_ok_button().text=="USE BOTH ITEMS" and not controls._dialog.get_ok_button().disabled,"unchanged live confirmation")
	await click(controls._dialog.get_cancel_button())
	need(team.tactics.held==before and not team.tactics._combo_used,"combo Cancel preserves both copies")
	await click(controls._entry)
	await click(choice(controls,"tactical_combo",&"swing.contact"))
	await click(controls._dialog.get_ok_button())
	need(team.tactics.held.is_empty() and team.tactics._combo_used and team.tactics.locked_swing(lab._match_state)==&"swing.contact","actual combo consumes two copies once and locks Contact")
	need(controls._entry.text.contains("Tape + Plan") and controls._entry.text.contains("this at-bat"),"live applied state uses plain text")
	var checkout:String=Copy.play_text("No copy consumed. Uses your once-game transfer and this PA's supply allowance.")
	need(checkout.contains("No extra item") and checkout.contains("once-per-game transfer") and checkout.contains("at-bat"),"checkout limits remain clear")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak"),"no installed slot written")
	lab.queue_free()
	await frames()
	await TestAudioDrain.finish(get_tree())
	print("TACTICAL_PLAYER_COPY_RESULT failures=",failures," actual_combo=true no_game_settlement=true installed_write=false")
	get_tree().quit(int(failures>0))
