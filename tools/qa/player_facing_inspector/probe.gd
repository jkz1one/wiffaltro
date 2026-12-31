extends Node
const Copy=preload("res://src/presentation/season/successor_dynasty_owner_v1/player_item_copy.gd")
class PlayerApp:
	extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd"
	func starter_player()->bool:return true

var failures:int=0
func need(ok:bool,message:String)->void:
	if not ok:
		failures+=1
		printerr("PLAYER_INSPECTOR_FAIL ",message)

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("exercise")

func exercise()->void:
	var app:=PlayerApp.new()
	add_child(app)
	await get_tree().process_frame
	var player:PlayerDefinition=ProgressionMatchAdapter.from_profile(SeasonPlayerCatalog.profile(SeasonPlayerCatalog.ids()[0]),7)
	need(player!=null and app.menu!=null,"actual detached player and successor app")
	if player==null or app.menu==null:
		get_tree().quit(1)
		return
	var before:Array=[]
	for pitch:PitchDefinition in player.starting_pitches:
		before.append([pitch.id,pitch.mastery_level,pitch.nominal_velocity_mps,pitch.mastery_movement_scale,pitch.mastery_noise_scale,pitch.mastery_late_bias])
	var focus:Button=Button.new()
	focus.text="Open player details"
	app.menu.add_child(focus)
	focus.grab_focus()
	await get_tree().process_frame
	var inspector:=SeasonPlayerInspector.open_from(app.menu,player)
	await get_tree().process_frame
	await get_tree().process_frame
	var lines:Array[String]=[]
	for label:Node in inspector.body.find_children("*","Label",true,false):
		lines.append(label.text)
	var shown:String="\n".join(lines)
	need(inspector.visible and get_tree().paused,"actual inspector opens and pauses")
	need(shown.contains(player.display_name) and shown.contains("Pitch mastery improves each pitch's speed or break."),"plain text and real player name")
	need(shown.contains("REPERTOIRE • %d / %d slots"%[player.starting_pitches.size(),player.pitch_capacity]),"original pitch capacity")
	for recipe:PitchDefinition in player.starting_pitches:
		need(shown.contains(Copy.play_text("Next level: "+PitchMastery.next_effect(recipe))),"real next mastery effect")
	need(shown.contains("Break:") and shown.contains("Pitch error:") and not shown.contains("Working calibration") and not shown.contains("execution spread ×") and not shown.contains("aerodynamic movement scale"),"readable base and upgrade descriptions")
	need(Copy.play_text("Next level: Redistribute continuous movement later: early weight −0.18, late weight +0.18.").contains("18% less of base movement early, 18% more late"),"exact shifted break")
	need(Copy.play_text("Next level: Execution spread ×0.92; speed identity and seeded natural wobble remain.").contains("8%"),"exact accuracy improvement")
	need(Copy.play_text("Next level: +2.5% of authored recipe speed (m/s), before effort and temporary modifiers.").contains("2.5%"),"exact speed improvement")
	for id:String in ["A10","C02","C03",SeasonTacticalCatalog.HEAT,SeasonTacticalCatalog.BASE]:
		var item:Dictionary=SeasonTacticalCatalog.item(id)
		need(not item.is_empty() and Copy.play_text(str(item.get("effect","")))==Copy.player_effect_copy(id),"exact supply %s"%id)
	need(Copy.play_text("Choose a supply to review. One activation per club per PA.").contains("Each team can use one per at-bat."),"one-per-batter rule retained")
	var after:Array=[]
	for pitch:PitchDefinition in player.starting_pitches:
		after.append([pitch.id,pitch.mastery_level,pitch.nominal_velocity_mps,pitch.mastery_movement_scale,pitch.mastery_noise_scale,pitch.mastery_late_bias])
	need(before==after,"authored player data was not changed")
	inspector.close()
	await get_tree().process_frame
	need(not get_tree().paused and focus.has_focus(),"close resumes exact previous focus")
	print("PLAYER_INSPECTOR_RESULT failures=",failures," pitches=",before.size()," actual_open=true no_game=true")
	app.queue_free()
	await get_tree().process_frame
	get_tree().quit(int(failures>0))
