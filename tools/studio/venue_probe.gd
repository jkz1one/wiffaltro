extends Node
const Venue=preload("res://studio/venue_document.gd")
const Roster=preload("res://studio/roster_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("STUDIO_VENUE_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var reopen:=OS.get_environment("WIFFALTRO_STUDIO_VENUE_REOPEN")
	if not reopen.is_empty():
		var saved:=Venue.open_revision(reopen)
		need(not saved.is_empty() and Venue.encode(saved).sha256_text()==reopen and reopen in Venue.revisions(),"cold exact draft and browser")
		var preview:=Venue.preview(saved)
		need(not preview.is_empty() and preview.ledger.view().salvage_cleared and preview.layout.obstacles.size()==2,"cold actual layout authority")
		need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no actual Career save")
		print("STUDIO_VENUE_COLD failures=",failures)
		get_tree().quit(0 if failures==0 else 1);return
	var draft:=Venue.new_document()
	var baseline:=Venue.preview(draft)
	need(not baseline.is_empty(),"actual new yard ledger and snapshot")
	if baseline.is_empty():get_tree().quit(1);return
	need(Venue.set_placement(draft,true,"O-L1","O-R1",90).is_empty(),"fixed car still consumes all live capacity")
	var changed:=Venue.set_placement(draft,true,"O-L1","O-R1",90,true)
	var preview:=Venue.preview(changed)
	need(not preview.is_empty(),"actual legal drafted and applied starter placements")
	if preview.is_empty():get_tree().quit(1);return
	need(preview.layout.receiver=="starter-v1:ST-079" and preview.layout.obstacles.size()==2 and preview.stock==baseline.stock and preview.ledger.balance()==0 and preview.ledger.view().salvage_cleared and preview.ledger.revision()==3,"exact real owned placements and no spending")
	need(Venue.set_placement(draft,true,"O-L1","O-L1",0).is_empty(),"actual duplicate site refused")
	need(Venue.set_placement(draft,true,"fake","O-R1",90).is_empty(),"unknown place refused")
	need(Venue.set_placement(draft,true,"O-L1","O-R1",45).is_empty(),"invalid yaw refused")
	var saved:=Venue.save_revision(changed)
	need(not saved.is_empty() and Venue.encode(Venue.open_revision(saved.get_file().get_basename()))==Venue.encode(changed),"exact saved starter yard")
	var match_state:=Roster.exhibition(Roster.new_document(),"player.bailey_quinn")
	var snapshot: Dictionary=preview.snapshot
	# The same real fixture projection used by the game; not a generated
	# Career result or entitlement. The layout is a new detached club.
	var synthetic:=SeasonState.new()
	synthetic.season_seed=Venue.SEED
	synthetic.home_property=snapshot
	var fixture: Dictionary={"id":0,"away":1,"home":0,"neutral":false}
	var mounted:=StadiumLayoutSnapshot.for_fixture(synthetic,fixture)
	need(not mounted.is_empty() and StadiumLayoutSnapshot.valid(mounted) and StadiumLayoutSnapshot.matches(mounted,preview.ledger),"actual field fixture projection")
	if mounted.is_empty():get_tree().quit(1);return
	match_state.stadium=mounted
	var lab:=PitchBatLab.new();lab._configured_match=match_state;lab._stadium_ledger=preview.ledger;lab._player_home=true;lab._managed_match=true
	add_child(lab);await get_tree().process_frame
	need(lab._match_state==match_state and lab.has_meta("stadium_property"),"actual field property mounted")
	if lab.has_meta("stadium_property"):
		var property: StadiumPropertyGeometry=lab.get_meta("stadium_property")
		need(property.objects.has("starter-v1:ST-001") and property.objects.has("starter-v1:ST-003") and property.objects.has("starter-v1:ST-079"),"all three exact staged starter copies mounted")
		PitchBatLabFeelSupport.skip_match_presentation(lab)
		var press:=InputEventAction.new();press.action=&"pitch_release";press.pressed=true;lab._unhandled_input(press)
		await get_tree().create_timer(0.18).timeout
		var release:=InputEventAction.new();release.action=&"pitch_release";release.pressed=false;lab._unhandled_input(release)
		need(lab._throw_number>0 and lab._pitch_actor.running,"actual pitch with prototype venue")
	lab.queue_free();await get_tree().process_frame
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no real Career save")
	print("STUDIO_VENUE_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
