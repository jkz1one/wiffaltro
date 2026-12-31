extends Node
## Score/geometry fixture ONLY: never create a Career basis, physical reports,
## paid results, title, installed slot, or entitlement.
const Fixtures=preload("res://src/gameplay/season/successor_live_play_v1/physical_fixtures.gd")
const Equipment=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_equipment_base.gd")
const Playoffs=preload("res://src/gameplay/season/successor_live_play_v1/playoffs.gd")
const Named=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_named_base.gd")
const Progress=preload("res://src/gameplay/season/successor_dynasty_owner_v1/common_progress.gd")
const Ordinary=preload("res://src/gameplay/season/successor_live_play_v1/progress.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
var failures:=0
var checks:=0
func need(ok:bool,label:String)->void:
	checks+=1
	if not ok: failures+=1;printerr("EQUIPMENT_UPPER_MISSED_FAIL ",label)
func _ready()->void:
	call_deferred("exercise")
func exercise()->void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay identity")
	for tier:int in [2,3,4]:
		var season:=SeasonState.new()
		season.league_rules=LeagueRules.capture_tier("equipment",tier)
		season.phase=SeasonState.Phase.SEMIFINAL
		season.playoff_seeds.assign([2,4,1,5])
		season.semifinals.assign([{"id":30,"round":10,"home":2,"away":5},{"id":31,"round":10,"home":4,"away":1}])
		for id:int in range(30): season.results.append({"id":id})
		need(ClubCareer.same(Fixtures._equipment_cpu_playoff_bracket_fixture(season,20),season.semifinals[0]),"first exact semifinal")
		need(Fixtures.equipment_cpu_playoff_fixture(season,tier).is_empty() and Equipment.project_equipment_cpu_playoffs(season,[],tier).is_empty(),"score-only fixture cannot enter native projection")
		var wrong:Dictionary=season.semifinals[0].duplicate()
		season.semifinals[0].away=0
		need(Fixtures._equipment_cpu_playoff_bracket_fixture(season,20).is_empty(),"foreign club not admitted")
		season.semifinals[0]=wrong
		var row:Dictionary=wrong.duplicate();row.away_runs=7;row.home_runs=3
		season.results.append(row)
		need(ClubCareer.same(Fixtures._equipment_cpu_playoff_bracket_fixture(season,21),season.semifinals[1]),"second exact semifinal")
		season.results[30].home_runs=7
		need(Fixtures._equipment_cpu_playoff_bracket_fixture(season,21).is_empty(),"tied score refused")
		season.results[30].home_runs=3
		row=season.semifinals[1].duplicate();row.away_runs=2;row.home_runs=5
		season.results.append(row)
		need(Playoffs.seed_final(season),"native neutral final seeding")
		need(ClubCareer.same(Fixtures._equipment_cpu_playoff_bracket_fixture(season,22),{"id":32,"round":11,"home":4,"away":5,"neutral":true}),"rank-derived final")
		season.final_fixture.home=1
		need(Fixtures._equipment_cpu_playoff_bracket_fixture(season,22).is_empty(),"wrong final refused")
		season.playoff_seeds[0]=0
		need(Fixtures._equipment_cpu_playoff_bracket_fixture(season,22).is_empty(),"managed bracket refused")
		need(Fixtures.equipment_cpu_playoff_fixture(season,1).is_empty() and Equipment.project_equipment_cpu_playoffs(null,[],tier).is_empty(),"wrong tier or absent physical prefix refused")
	var rows: Array=[]
	for i:int in range(3):
		rows.append({"fixture":30+i,"request":"a".repeat(64),"report":{}})
		need(Named.equipment_cpu_playoff_rows_shape(rows),"bounded chronological journal shape")
	var reorder:=rows.duplicate(true);reorder[1].fixture=32
	need(not Named.equipment_cpu_playoff_rows_shape(reorder),"wrong chronological index refused")
	var missing:=rows.duplicate(true);missing[0].erase("request")
	need(not Named.equipment_cpu_playoff_rows_shape(missing),"missing request refused")
	var extra:=rows.duplicate(true);extra.append(rows[2])
	need(not Named.equipment_cpu_playoff_rows_shape(extra),"extra CPU report refused")
	need(Named.equipment_d4_cpu_playoff_next({},{"cpu_playoffs":rows.slice(0,1)}) and Named.equipment_d4_cpu_playoff_next({"cpu_playoffs":rows.slice(0,2)},{"cpu_playoffs":rows}),"single row append shape")
	need(not Named.equipment_d4_cpu_playoff_next({"cpu_playoffs":rows.slice(0,1)},{"cpu_playoffs":rows}) and not Named.equipment_d4_cpu_playoff_next({"semifinal":{}},{"semifinal":{},"cpu_playoffs":rows.slice(0,1)}),"skip or managed mixing refused")
	need(Named.equipment_d4_cpu_playoff_plan({"cpu_playoffs":rows}).is_empty() and Named.stage_equipment_d4_cpu_playoff({},{},"",{}).is_empty(),"no bound native projection")
	need(not Named.equipment_d4_close_ready({"cpu_playoffs":rows},null) and Named.seal_equipment_d4_close({"cpu_playoffs":rows},null,{}).is_empty(),"no physical close")
	for tier:int in [2,3,4]:
		need(Progress.fold_installed_equipment_cpu_missed({},null,"",tier).is_empty(),"no detached close entitlement")
		if tier>2: need(not Ordinary._equipment_cpu_missed_counts_scope(null,tier),"no contribution capture without physical season")
	need(Named.equipment_d3_cpu_playoff_next({},{"cpu_playoffs":rows.slice(0,1)}) and Named.equipment_d3_cpu_playoff_next({"cpu_playoffs":rows.slice(0,2)},{"cpu_playoffs":rows}),"D3 exact one-row append shape")
	need(not Named.equipment_d3_cpu_playoff_next({"cpu_playoffs":rows.slice(0,1)},{"cpu_playoffs":rows}) and not Named.equipment_d3_cpu_playoff_next({"managed_semifinal":[]},{"managed_semifinal":[],"cpu_playoffs":rows.slice(0,1)}),"D3 skip or managed mixing refused")
	need(Named.equipment_d3_cpu_playoff_plan({"cpu_playoffs":rows}).is_empty() and Named.stage_equipment_d3_cpu_playoff({},{},"",{}).is_empty(),"D3 no bound physical prefix")
	need(not Named.equipment_d3_managed_close_ready({"cpu_playoffs":rows},null) and Named.seal_equipment_d3_managed_close({"cpu_playoffs":rows},null,{}).is_empty(),"D3 no absent close entitlement")
	# Previously earned difficulty remains available; this is a pure choice
	# predicate, not a title grant or a fabricated Career.
	need(not Named.equipment_d4_choice_earned({"equipment:2":true}),"D3 miss with no title never grants D4")
	need(Named.equipment_d4_choice_earned({"equipment:2":true,"equipment:3":true}),"D3 miss retains earned D4 access")
	need(Named.equipment_d4_choice_earned({"equipment:2":true,"equipment:3":true,"equipment:4":true}),"D4 title does not hide already earned choice")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	print("EQUIPMENT_UPPER_MISSED_CONTROLLED checks=",checks," failures=",failures," physical=false installed=false")
	get_tree().quit(0 if failures==0 else 1)
