extends Node
const Workspace=preload("res://studio/workspace_document.gd")
const Roster=preload("res://studio/roster_document.gd")
const Pitch=preload("res://studio/pitch_document.gd")
const Economy=preload("res://studio/economy_document.gd")
const Venue=preload("res://studio/venue_document.gd")
const League=preload("res://studio/league_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("STUDIO_WORKSPACE_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var player_id: String="player.bailey_quinn"
	var reopen:=OS.get_environment("WIFFALTRO_STUDIO_WORKSPACE_REOPEN")
	if not reopen.is_empty():
		var saved:=Workspace.open_revision(reopen)
		need(not saved.is_empty() and Workspace.encode(saved).sha256_text()==reopen and Workspace.diff(saved).size()==(10 if saved.get("schema")==Workspace.SCHEMA_V2 else 3),"cold exact combined workspace")
		if saved.get("schema")==Workspace.SCHEMA_V2:
			need(Workspace.field_trial(saved,player_id).has("ledger") and Workspace.reward_trial(saved,"earnings:3",7,2).proposed==22,"cold actual mounted yard and reward trial")
		need(Workspace.exhibition(saved,player_id)!=null and Workspace.price_trial(saved,"BAT-CON-01",1,0).after==7,"cold real match and ledger")
		need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
		print("STUDIO_WORKSPACE_COLD failures=",failures)
		get_tree().quit(0 if failures==0 else 1);return
	var baseline:=Workspace.baseline()
	if baseline.is_empty():get_tree().quit(1);return
	var authored:=Workspace.preview_player(baseline,player_id)
	if authored==null:get_tree().quit(1);return
	var id: String=String(authored.starting_pitches[0].id)
	var stats: Dictionary=Roster.profile(baseline.roster,player_id).stats
	stats.contact=10 if stats.contact!=10 else 9
	var roster:=Roster.set_stats(baseline.roster,player_id,stats)
	var base_recipe:=Pitch.preview_recipe(baseline.pitch,id)
	var tuned:=Pitch.set_value(baseline.pitch,id,"nominal_velocity_mps",base_recipe.nominal_velocity_mps+2)
	var economy:=Economy.set_price(baseline.economy,"BAT-CON-01",11)
	var workspace:=Workspace.create(roster,tuned,economy)
	need(not workspace.is_empty() and Workspace.diff(workspace).size()==3,"three actual changes from distinct domains")
	if workspace.is_empty():get_tree().quit(1);return
	var edited:=Workspace.preview_player(workspace,player_id)
	var expected:=Pitch.materialized_recipe(tuned,id,authored.starting_pitches[0].mastery_level,int(authored.pitching_style))
	need(edited!=null and edited.contact==stats.contact and edited.starting_pitches.size()==authored.starting_pitches.size() and edited.starting_pitches[0].id==authored.starting_pitches[0].id and is_equal_approx(edited.starting_pitches[0].nominal_velocity_mps,expected.nominal_velocity_mps),"combined detached roster and pitch preview")
	var match_state:=Workspace.exhibition(workspace,player_id)
	need(match_state!=null and match_state.home_team.current_pitcher().definition.contact==stats.contact and is_equal_approx(match_state.home_team.current_pitcher().definition.starting_pitches[0].nominal_velocity_mps,expected.nominal_velocity_mps),"combined actual match state")
	need(Workspace.price_trial(workspace,"BAT-CON-01",1,0).after==7,"combined price document actual ledger")
	var changed_base:=workspace.duplicate(true);changed_base.pitch.base_id="stale"
	need(Workspace.validate(changed_base).is_empty(),"stale component refused")
	var encoded:=Workspace.encode(workspace)
	need(Workspace.encode(Workspace.decode(encoded))==encoded,"portable exact data round trip")
	var path:=Workspace.save_revision(workspace)
	need(not path.is_empty() and Workspace.encode(Workspace.open_revision(path.get_file().get_basename()))==encoded,"immutable exact workspace revision")
	if not path.is_empty():print("STUDIO_WORKSPACE_REVISION ",path.get_file().get_basename())
	var venue:=Venue.set_placement(baseline.venue,true,"O-L1","O-R1",90,true)
	var league:=League.set_deltas(baseline.league,"earnings:3",2,-3)
	var expanded:=Workspace.extend(workspace)
	need(not expanded.is_empty() and Workspace.diff(expanded).size()==3 and Workspace.encode(workspace)==encoded,"explicit upgrade preserves original")
	var all:=Workspace.create_v2(roster,tuned,economy,venue,league)
	need(Workspace.diff(all).size()==10,"all five domains in one review")
	var combined:=Workspace.field_trial(all,player_id)
	need(combined.has("ledger") and combined.state.home_team.current_pitcher().definition.contact==stats.contact,"actual edited yard and roster")
	need(Workspace.reward_trial(all,"earnings:3",7,2).proposed==22 and Workspace.reward_trial(all,"earnings:3",0,9).proposed==7,"actual league scenario")
	need(Workspace.price_trial(all,"BAT-CON-01",1,0).after==7,"actual ledger unchanged by proposal")
	var invalid:=all.duplicate(true);invalid.league.base_id="stale"
	need(Workspace.validate(invalid).is_empty(),"stale new domain refused")
	var all_path:=Workspace.save_revision(all)
	need(not all_path.is_empty() and Workspace.encode(Workspace.open_revision(all_path.get_file().get_basename()))==Workspace.encode(all),"immutable V2 round trip")
	if not all_path.is_empty():print("STUDIO_WORKSPACE_V2_REVISION ",all_path.get_file().get_basename())
	need(Workspace.encode(Workspace.open_revision(path.get_file().get_basename()))==encoded,"original V1 exact revision")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
	print("STUDIO_WORKSPACE_CONTROLLED failures=",failures)
	get_tree().quit(0 if failures==0 else 1)
