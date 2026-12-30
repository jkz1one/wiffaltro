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
	var assets:=Venue.asset_catalog()
	need(assets.size()==StadiumCatalog.ROWS.size()+2+1+StadiumWallPieceCatalog.DATA.size(),"three actual ownership registers")
	var q:=Venue.asset_quote("ST-037",4,true)
	need(q.get("cost")==560 and q.get("blueprint_cost")==300 and q.get("repeat_cost")==260,"actual four light pole and repeat quote")
	need(not Venue.asset_quote("ST-037",4,false).ok,"fresh club cannot order locked lights")
	q=Venue.asset_quote("ST-001",1,false)
	need(q.get("cost")==40 and q.get("blueprint_cost")==0 and q.get("repeat_cost")==40,"actual starter blueprint already owned")
	q=Venue.asset_quote("ST-090",2,true)
	need(q.get("cost")==860 and q.get("repeat_cost")==320,"actual electronic-board authority")
	q=Venue.asset_quote("ST-024-L",2,true)
	need(q.get("cost")==390 and q.get("repeat_cost")==30,"actual wall-piece variant quote")
	q=Venue.asset_quote("ST-062a",1,true)
	need(q.ok and q.cost==115 and q.repeat_cost==-1 and not Venue.asset_quote("ST-062a",2,true).ok,"one entitlement style cannot repeat")
	var reward: String=""
	for id: String in assets:
		if assets[id].kind=="reward":reward=id;break
	need(not reward.is_empty() and not Venue.asset_quote(reward,1,true).ok,"earned trophy never purchasable")
	need(not Venue.asset_quote("ST-037",21,true).ok and not Venue.asset_quote("missing",1,true).ok,"bounded trial, unknown asset")
	for id: String in assets:
		var row: Dictionary=assets[id]
		var one:=Venue.asset_quote(id,1,true)
		if row.kind=="reward":
			need(not one.ok,"earned asset refusal "+id)
		elif row.kind=="style":
			need(one.ok and one.get("cost")==row.blueprint_price and one.get("repeat_cost")==-1,"one style entitlement "+id)
		else:
			var expected: int=row.copy_price+(0 if row.starter else row.blueprint_price)
			need(one.ok and one.get("cost")==expected and one.get("repeat_cost")==row.copy_price,"authored first/repeat quote "+id)
	print("STUDIO_VENUE_ASSET_CATALOG ",assets.size()," exact registered rows; no Career changes")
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
