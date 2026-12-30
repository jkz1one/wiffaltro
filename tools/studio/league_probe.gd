extends Node
const League=preload("res://studio/league_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("STUDIO_LEAGUE_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var reopen:=OS.get_environment("WIFFALTRO_STUDIO_LEAGUE_REOPEN")
	if not reopen.is_empty():
		var saved:=League.open_revision(reopen)
		need(not saved.is_empty() and League.encode(saved).sha256_text()==reopen and reopen in League.revisions(),"exact cold league proposal")
		var result:=League.scenario(saved,"earnings:3",7,2)
		need(not result.is_empty() and result.current==20 and result.proposed==22,"cold base/proposed distinction")
		print("STUDIO_LEAGUE_COLD failures=",failures)
		get_tree().quit(0 if failures==0 else 1);return
	var rows:=League.catalog()
	var draft:=League.new_document()
	need(rows.size()==45 and not draft.is_empty(),"nine leagues by five actual rule profiles")
	if draft.is_empty():get_tree().quit(1);return
	for id: String in rows:
		need(not League.scenario(draft,id,7,2).is_empty() and not League.scenario(draft,id,2,7).is_empty(),"real winning and losing income "+id)
	need(League.scenario(draft,"standard:4",7,2).current==18 and rows["standard:4"].sponsor_term==SeasonSponsorCatalog.D4_RULE,"actual Standard top-tier base and term")
	need(League.scenario(draft,"sponsorship:0",7,2).current==16 and League.scenario(draft,"sponsorship:0",2,7).current==10 and rows["sponsorship:0"].capacity.sponsors==6,"actual Sponsorship base economy")
	need(League.scenario(draft,"earnings:3",7,2).current==20 and League.scenario(draft,"earnings:3",0,9).current==10,"actual Earnings margin and minimum")
	need(League.scenario(draft,"doubleheader:4",7,2).sweep_bonus==6 and rows["equipment:0"].capacity.held==1,"actual pair bonus and Equipment capacity")
	need(League.scenario(draft,"scramble:4",3,3).is_empty(),"invalid tied outcome refused")
	var changed:=League.set_deltas(draft,"earnings:3",2,-3)
	var actual:=League.scenario(changed,"earnings:3",7,2)
	need(actual.current==20 and actual.proposed==22 and League.scenario(changed,"earnings:3",0,9).proposed==7,"draft delta separated from actual reward")
	need(League.set_deltas(draft,"earnings:3",0,-11).is_empty(),"negative payout proposal refused")
	var path:=League.save_revision(changed)
	need(not path.is_empty() and League.encode(League.open_revision(path.get_file().get_basename()))==League.encode(changed),"immutable compatible league proposal")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no Career save")
	print("STUDIO_LEAGUE_CONTROLLED failures=",failures," real_profiles=",rows.size()," no_entitlement=true")
	get_tree().quit(0 if failures==0 else 1)
