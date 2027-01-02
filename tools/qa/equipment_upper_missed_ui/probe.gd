extends Node
## Detached presentation fixture. No Career created; Store must refuse it.
const Menu=preload("res://src/presentation/season/successor_dynasty_owner_v1/menu.gd")
const Named=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_named_base.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
class ViewApp extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd":
	var observed: Array[String]=[]
	func starter_player()->bool:return true
	func play_installed_dugout_d1_cpu(expected:PackedByteArray)->void:
		if _installed_dugout_d1_round_menu(expected): observed.append("cpu")
	func request_installed_dugout_d1_close(expected:PackedByteArray)->void:
		if expected==saved_bytes: observed.append("close")
	func cancel_installed_dugout_d1_cpu()->void:
		if installed_dugout_d1_cpu_running(): observed.append("cancel")
var checks:=0
var failures:=0
func need(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("EQUIPMENT_MISSED_UI_FAIL ",label)
func find_button(menu:Node,text:String)->Button:
	for node:Node in menu.find_children("*","Button",true,false):
		if node.text==text and node.visible:return node
	return null
func has_note(menu:Node,fragment:String)->bool:
	for node:Node in menu.find_children("*","Label",true,false):
		if node.visible and node.text.contains(fragment):return true
	return false
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay signature")
	var app:=ViewApp.new()
	app.saved_bytes=PackedByteArray([2,4,6])
	var menu:=Menu.new();app.menu=menu
	var root:=Control.new();add_child(root);root.size=Vector2(1000,650);root.add_child(menu);menu.build(app)
	for tier:int in [3,4]:
		for size: Vector2 in [Vector2(1000,650),Vector2(700,400)]:
			root.size=size
			for count:int in 4:
				var scores:Array=[]
				for i:int in count:scores.append([i+3,i+5])
				app.installed_dugout_d1_draft={"state":"equipment_d%d_cpu_playoffs"%tier,"bytes":app.saved_bytes.duplicate(),"credits":1200,"cash":80,"missed_playoff_scores":scores,"missed_playoff_available":count<3,"close_available":count==3}
				menu.render();await get_tree().process_frame
				var action:String="CLOSE EQUIPMENT D%d SEASON"%tier if count==3 else ("SIMULATE FINAL" if count==2 else "SIMULATE SEMIFINAL %d"%(count+1))
				var button:=find_button(menu,action)
				need(button!=null,"correct distinct next action %s"%action)
				need(find_button(menu,"SETTLE EQUIPMENT D%d REGULAR"%tier) == null,"no extra payout/settle button")
				need(find_button(menu,"PLAY EQUIPMENT D%d SEMIFINAL"%tier)==null,"no managed semifinal")
				need(find_button(menu,"PLAY FINAL")==null and find_button(menu,"PLAY SEMIFINAL 1")==null and find_button(menu,"PLAY SEMIFINAL 2")==null,"no misleading play label")
				if button!=null:
					var previous:=app.observed.size();button.pressed.emit()
					need(app.observed.size()==previous+1 and app.observed.back()==("close" if count==3 else "cpu"),"correct bound callback")
			app.installed_dugout_d1_draft.missed_playoff_available=true
			app.installed_dugout_d1_draft.close_available=false
			app.ai_runner=Node.new()
			menu.render();await get_tree().process_frame
			var cancel:=find_button(menu,"CANCEL SIMULATION")
			need(cancel!=null and find_button(menu,"SIMULATE FINAL")==null and find_button(menu,"CANCEL CPU GAME")==null,"busy cancel only")
			if cancel!=null:cancel.pressed.emit();need(app.observed.back()=="cancel","actual cancel state")
			app.ai_runner.free();app.ai_runner=null
	# Same menu render path and exact authored pitch name; no selection/write.
	var recipe: String="pitch.sidearm_slider"
	var caption: String="SCOUT "+PitchCatalogPresentation.recipe(StringName(recipe)).display_name.to_upper()
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		for tier:int in [3,4]:
			var stub:Dictionary={"state":"equipment_d3_later_paid" if tier==3 else "equipment_d4_regular_paid","bytes":app.saved_bytes.duplicate(),"credits":1200,"cash":80,"last_game":5,"last_score":[3,5],"last_cpu_scores":[],"game":5,"score":[3,5],"cpu_scores":[],"shop_available":true,"scout_choices":[recipe],"scout_game":6}
			app.installed_dugout_d1_draft=stub
			menu.render();await get_tree().process_frame
			need(find_button(menu,caption)!=null and find_button(menu,"OPEN SEASON SHOP")!=null,"full pitch and shop action D%d"%tier)
			need(has_note(menu,"at release") and has_note(menu,"reliever") and has_note(menu,"No aim or accuracy bonus"),"real Film Room effect D%d"%tier)
			need(has_note(menu,"closes the Shop for this game"),"regular shop cutoff D%d"%tier)
		app.installed_dugout_d1_draft={"state":"equipment_d3_later_paid","bytes":app.saved_bytes.duplicate(),"credits":1200,"cash":80,"last_game":10,"last_score":[3,5],"last_cpu_scores":[],"regular_seeded":true,"regular_seeds":[0,1,2,3],"semifinal_pregame":{"away_name":"Yard Club","home_name":"Rivets","sibling_away":"A","sibling_home":"B","scout":""},"scout_choices":[recipe]}
		menu.render();await get_tree().process_frame
		need(find_button(menu,caption)!=null and has_note(menu,"at release") and not has_note(menu,"closes the Shop for this game"),"semifinal effect without regular shop cutoff")
	need(not Store.start_installed_dugout_d1_cpu(app) and Store.complete_installed_equipment_d4_managed(app).is_empty() and Store.complete_installed_equipment_d3_managed(app).is_empty(),"detached UI cannot write or launch native CPU")
	for titles:Dictionary in [{"equipment:2":true},{"equipment:2":true,"equipment:3":true},{"equipment:2":true,"equipment:3":true,"equipment:4":true}]:
		app.installed_dugout_d1_draft={"state":"equipment_d3_closed","bytes":app.saved_bytes.duplicate(),"credits":1240,"cash":80,"equipment_d3_rollover_available":true,
			"equipment_d4_available":Named.equipment_d4_choice_earned(titles),"season_close":{"award":{"total":40,"finish":"missed"}}}
		menu.render();await get_tree().process_frame
		need((find_button(menu,"DRAFT EQUIPMENT D4")!=null)==titles.has("equipment:3"),"prior D4 choice retained, no new unlock from a miss")
		need(find_button(menu,"DRAFT NEXT EQUIPMENT D3 SEASON")!=null,"same-tier retry always offered")
	for tier:int in [3,4]:
		for finish:String in ["missed","semifinal","runner_up","champion"]:
			for has_title:bool in [false,true]:
				app.installed_dugout_d1_draft={"state":"equipment_d%d_closed"%tier,"bytes":app.saved_bytes.duplicate(),"credits":1240,"cash":80,
					"season_close":{"award":{"total":40,"finish":finish},"aggregate":{"titles":{"equipment:3":true} if has_title else {"equipment:2":true}}}}
				app.installed_dugout_d1_draft["equipment_d%d_rollover_available"%tier]=true
				menu.render();await get_tree().process_frame
				need((find_button(menu,"START DYNASTY DRAFT…")!=null)==has_title,"earned Dynasty remains available D%d %s"%[tier,finish])
				need(app._equipment_dynasty_start_ready(app.saved_bytes)==has_title,"correct real App guard")
				need(not app._equipment_dynasty_start_ready(PackedByteArray([9])),"stale bytes refused")
				need(find_button(menu,"DRAFT NEXT EQUIPMENT D%d SEASON"%tier)!=null,"retry preserved")
				need(Store.write_installed_equipment_dynasty_birth(app,app.saved_bytes).is_empty(),"detached view cannot birth")
	for lane:String in ["dugout_d4_closed","dugout_d4_retry_closed"]:
		for has_title:bool in [false,true]:
			app.installed_dugout_d1_draft={"state":lane,"tier":4,"bytes":app.saved_bytes.duplicate(),"credits":1400,"cash":142,
				"d4_dynasty_available":has_title,"d4_cpu_final_score":[2,5],"d4_close_credits":88,"retry_final_score":[2,5],"retry_close_credits":88}
			menu.render();await get_tree().process_frame
			need((find_button(menu,"START DYNASTY DRAFT…")!=null)==has_title,"Dugout D4 closed menu historic title route")
			need(app._dugout_d4_dynasty_start_ready(app.saved_bytes)==has_title,"Dugout D4 exact App guard")
			need(not app._dugout_d4_dynasty_start_ready(PackedByteArray([0])),"Dugout D4 stale request refuses")
			need(find_button(menu,"PREVIEW NEXT DUGOUT D4 SEASON")!=null,"Dugout D4 retry still offered")
			need(Store.write_installed_dugout_d4_dynasty_birth(app,app.saved_bytes).is_empty(),"detached Dugout D4 cannot write")
			app._dugout_d4_retry_preview={"test":true}
			need(not app._dugout_d4_dynasty_start_ready(app.saved_bytes),"separate next-season preview guards Dynasty")
			app._dugout_d4_retry_preview={}
			app._busy=true
			need(not app._dugout_d4_dynasty_start_ready(app.saved_bytes),"busy D4 refuses")
			app._busy=false
	for has_title:bool in [false,true]:
		app.installed_dugout_d1_draft={"state":"standard_d3_postseason_closed","tier":3,"bytes":app.saved_bytes.duplicate(),"credits":1400,"cash":142,
			"d3_final_close":{"title":has_title,"final_score":[32,2,5],"award":{"total":88}}}
		menu.render();await get_tree().process_frame
		need((find_button(menu,"START DYNASTY DRAFT…")!=null)==has_title,"Standard D3 title menu")
		need(app._standard_d3_dynasty_start_ready(app.saved_bytes)==has_title,"Standard D3 exact App guard")
		need(not app._standard_d3_dynasty_start_ready(PackedByteArray([0])),"Standard D3 stale request refuses")
		need((find_button(menu,"START STANDARD D4 DRAFT")!=null)==has_title,"Standard D4 choice retained")
		need(Store.write_installed_standard_d3_dynasty_birth(app,app.saved_bytes).is_empty(),"detached Standard cannot write")
		app._busy=true
		need(not app._standard_d3_dynasty_start_ready(app.saved_bytes),"busy Standard refuses")
		app._busy=false
	for finish:String in ["champion","runner_up","semifinal","missed"]:
		var title:bool=finish=="champion"
		var supported:bool=finish in ["champion","runner_up"]
		app.installed_dugout_d1_draft={"state":"standard_d4_postseason_closed","tier":4,"bytes":app.saved_bytes.duplicate(),"credits":1400,"cash":142,
			"d4_final_close":{"title":title,"final_score":[32,2,5],"award":{"total":88,"finish":finish}},"d4_scramble_ready":title}
		menu.render();await get_tree().process_frame
		need((find_button(menu,"START DYNASTY DRAFT…")!=null)==supported,"Standard D4 final close Dynasty action")
		need(app._standard_d4_dynasty_start_ready(app.saved_bytes)==supported,"exact Standard D4 App guard")
		need(not app._standard_d4_dynasty_start_ready(PackedByteArray([0])),"Standard D4 stale request refused")
		need((find_button(menu,"START SCRAMBLE DRAFT")!=null)==title,"existing Standard D4 Scramble option preserved")
		need(Store.write_installed_standard_d4_dynasty_birth(app,app.saved_bytes).is_empty(),"unbound Standard D4 cannot write")
		app.installed_dugout_d1_draft.d4_final_close.title=not title
		need(not app._standard_d4_dynasty_start_ready(app.saved_bytes),"contradictory D4 award refused")
		app.installed_dugout_d1_draft.d4_final_close.title=title
		app._busy=true
		need(not app._standard_d4_dynasty_start_ready(app.saved_bytes),"busy Standard D4 refused")
		app._busy=false
	# Standard D3 qualified loss must encounter the CPU-only neutral final,
	# then the paid season close rather than a managed final or replay.
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		var final:Dictionary={"id":32,"round":11,"home":2,"away":3,"neutral":true}
		app.installed_dugout_d1_draft={"state":"standard_d3_qualified_semifinals_paid","tier":3,"bytes":app.saved_bytes.duplicate(),"credits":950,"cash":142,"postseason_final_fixture":final}
		menu.render();await get_tree().process_frame
		need(find_button(menu,"SIMULATE FINAL")!=null and find_button(menu,"PLAY STANDARD D3 FINAL")==null,"D3 qualified loss CPU-only final")
		need(app._installed_standard_cpu_lane()=="standard_d3_missed_final","existing native Grand II runner lane")
		app.installed_dugout_d1_draft.d3_qualified_cpu_final_score=[32,3,5]
		menu.render();await get_tree().process_frame
		need(find_button(menu,"CLOSE SEASON")!=null and find_button(menu,"SIMULATE FINAL")==null,"paid semifinal CPU final cannot replay")
		need(Store.write_installed_standard_d3_missed_final(app.saved_bytes,null,app.installed_dugout_d1_draft).is_empty(),"unbound report refused")
		need(Store.close_installed_standard_d3_missed(app.saved_bytes,app.installed_dugout_d1_draft,null).is_empty(),"unbound close refused")
		app.installed_dugout_d1_draft.erase("d3_qualified_cpu_final_score")
		final.home=0
		menu.render();await get_tree().process_frame
		need(find_button(menu,"PLAY STANDARD D3 FINAL")!=null and find_button(menu,"SIMULATE FINAL")==null,"qualified managed Grand II preserved")
		app.installed_dugout_d1_draft={"state":"standard_d3_qualified_loss_closed","bytes":app.saved_bytes.duplicate(),"credits":1033,"cash":142,
			"d3_qualified_loss_close":{"ordinal":5,"award":{"total":83},"final_score":[32,3,5]}}
		menu.render();await get_tree().process_frame
		need(find_button(menu,"START NEXT STANDARD D3 SEASON")!=null and has_note(menu,"Eliminated in the semifinal."),"qualified loss next season")
		need(not has_note(menu,"Missed the playoffs."),"qualified loss not misrepresented")
		need(Store.write_installed_standard_d3_retry(app.saved_bytes,app.installed_dugout_d1_draft,null).is_empty(),"unbound retry refused")
	# Actual detached menu: valid paid runner-up gets a new season;
	# no promotion, title or Dynasty grant is inferred from the result.
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		var hash:String="a".repeat(64)
		var close:Dictionary={"version":1,"kind":"common-standard-d3-managed-final-close-v1","tier":3,"ordinal":5,
			"final_sha256":hash,"semifinals_sha256":hash,"season_sha256":hash,"run_sha256":hash,"awards_sha256":hash,
			"champion":1,"title":false,"final_score":[32,5,3],"opening_cash":142,"cash":150,"opening_credits":950,"closing_credits":1068,
			"award":{"version":4,"finish":"runner_up","wins":6,"finish_award":109,"record_bonus":9,"first_bonus":0,"total":118},"unlocked_tier":3}
		app.installed_dugout_d1_draft={"state":"standard_d3_postseason_closed","tier":3,"bytes":app.saved_bytes.duplicate(),"credits":1068,"cash":150,"d3_final_close":close}
		menu.render();await get_tree().process_frame
		need(find_button(menu,"START NEXT STANDARD D3 SEASON")!=null and has_note(menu,"RUNNER-UP"),"managed runner-up next season")
		need(find_button(menu,"START STANDARD D4 DRAFT")==null and find_button(menu,"START DYNASTY DRAFT…")==null,"no earned advancement forged")
		need(Store.standard_d3_retry_view_ready(app.installed_dugout_d1_draft),"exact close shape admits retry UI")
		need(Store.write_installed_standard_d3_retry(app.saved_bytes,app.installed_dugout_d1_draft,null).is_empty(),"detached runner-up retry refused")
		app._busy=true
		menu.render();await get_tree().process_frame
		need(find_button(menu,"START NEXT STANDARD D3 SEASON")==null,"busy retry hidden")
		app._busy=false
		close.ordinal=ClubCareer.MAX_RUNS
		menu.render();await get_tree().process_frame
		need(find_button(menu,"START NEXT STANDARD D3 SEASON")==null,"max ordinal retry hidden")
		close.ordinal=5
		app.installed_dugout_d1_draft.credits=1069
		menu.render();await get_tree().process_frame
		need(find_button(menu,"START NEXT STANDARD D3 SEASON")==null,"changed credits rejected")
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		for count:int in [0,1,2]:
			var scores:Array=[]
			for i:int in range(count): scores.append([30+i,2,5])
			app.installed_dugout_d1_draft={"state":"standard_d4_round_ten_paid","tier":4,"bytes":app.saved_bytes.duplicate(),"cash":150,"credits":1068,
				"d4_round_ten_settlement":{"scores":[[27,2,5],[28,2,5],[29,2,5]],"playoff_seeds":[1,2,3,4],"semifinals":[{"id":30,"round":10,"home":1,"away":4},{"id":31,"round":10,"home":2,"away":3}]},"d4_missed_semifinal_scores":scores}
			menu.render();await get_tree().process_frame
			need((find_button(menu,"SIMULATE SEMIFINAL %d"%(count+1))!=null)==(count<2),"D4 missed semifinal next action")
			need(find_button(menu,"PLAY STANDARD D4 SEMIFINAL")==null,"no managed game for nonqualifier")
			need(app._installed_standard_cpu_lane()==("standard_d4_cpu_final" if count==2 else "standard_d4_semifinal_held"),"D4 ordered native runner lane")
			need(Store.write_installed_standard_d4_semifinal_cpu(app.saved_bytes,null,app.installed_dugout_d1_draft).is_empty(),"unbound missed writer refused")
		app.installed_dugout_d1_draft={"state":"standard_d4_final_held","bytes":app.saved_bytes.duplicate(),"cash":150,"credits":1068,"d4_final_score":[32,2,5]}
		menu.render();await get_tree().process_frame
		need(find_button(menu,"CLOSE SEASON")!=null and find_button(menu,"SETTLE STANDARD D4 TITLE")==null,"plain final close for win or loss")
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		var seed:Dictionary={"scores":[[27,2,5],[28,2,5],[29,2,5]],"playoff_seeds":[1,2,3,4],"semifinals":[{"id":30,"round":10,"home":1,"away":4},{"id":31,"round":10,"home":2,"away":3}]}
		for qualified:bool in [false,true]:
			var fixture:Dictionary={"id":32,"round":11,"home":2,"away":3,"neutral":true}
			var view:Dictionary={"state":"standard_d4_semifinal_paid" if qualified else "standard_d4_round_ten_paid","bytes":app.saved_bytes.duplicate(),"cash":150,"credits":1068,"d4_round_ten_settlement":seed}
			if qualified:
				view.d4_semifinal_settlement={"scores":[[30,2,5],[31,2,5]],"final_fixture":fixture}
				view.postseason_final_fixture=fixture
			else:
				view.d4_missed_semifinal_scores=[[30,2,5],[31,2,5]]
			app.installed_dugout_d1_draft=view
			menu.render();await get_tree().process_frame
			need(find_button(menu,"SIMULATE FINAL")!=null and find_button(menu,"PLAY STANDARD D4 FINAL")==null,"D4 CPU Grand III final available")
			need(app._installed_standard_cpu_lane()=="standard_d4_cpu_final","dedicated CPU final runner lane")
			need(Store.write_installed_standard_d4_cpu_final(app.saved_bytes,null,view).is_empty(),"unbound final writer refused")
			view.d4_cpu_final_score=[32,2,5]
			menu.render();await get_tree().process_frame
			need(find_button(menu,"SIMULATE FINAL")==null and has_note(menu,"Grand III final: Away 2"),"saved final cannot replay")
			need(find_button(menu,"CLOSE SEASON")!=null and Store.standard_d4_final_close_ready(view),"D4 CPU season close available after final")
			need(Store.close_installed_standard_d4_final(app.saved_bytes,view,null).is_empty(),"unbound D4 close refused")
			app._busy=true
			menu.render();await get_tree().process_frame
			need(find_button(menu,"CLOSE SEASON")==null,"busy D4 season close hidden")
			app._busy=false
			if qualified:
				view.erase("d4_cpu_final_score");fixture.home=0
				menu.render();await get_tree().process_frame
				need(find_button(menu,"PLAY STANDARD D4 FINAL")!=null and find_button(menu,"SIMULATE FINAL")==null,"managed Grand III remains available")
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		for qualified:bool in [false,true]:
			app.installed_dugout_d1_draft={"state":"standard_d4_cpu_postseason_closed","bytes":app.saved_bytes.duplicate(),"cash":142,"credits":1037,
				"d4_cpu_final_close":{"qualified":qualified,"award":{"total":87 if qualified else 51},"final_score":[32,3,5]}}
			menu.render();await get_tree().process_frame
			need(has_note(menu,"Eliminated in the semifinal." if qualified else "Missed the playoffs."),"D4 correct final finish label")
			need(find_button(menu,"CLOSE SEASON")==null and find_button(menu,"SIMULATE FINAL")==null,"D4 CPU close cannot repeat")
			need(find_button(menu,"START DYNASTY DRAFT…")==null,"incomplete CPU receipt not eligible")
			var hash:String="a".repeat(64)
			var contract:Script=preload("res://src/gameplay/season/successor_dynasty_owner_v1/standard_d1_transition.gd")
			var payouts:Dictionary={}
			for club:int in [1,2]:
				payouts[str(club)]={"opening_cash":142,"cash":154 if club==2 else 160,
					"reward_event":{"op":"reward","rev":11,"game":32,"win":club==1},
					"sponsor_close":{"id":"sponsor-game-end:32","rev":12,"op":"sponsor_game_end","game":32}}
			var receipt:Dictionary={"version":1,"kind":"common-standard-d4-cpu-final-close-v1","tier":4,"ordinal":6,"qualified":qualified,
				"final_fixture":{"id":32,"round":11,"home":1,"away":2,"neutral":true},"semifinal_scores":[[30,2,5],[31,2,5]],
				"final_sha256":hash,"semifinals_sha256":hash,"season_sha256":hash,"run_sha256":hash,"awards_sha256":contract._slot_text(payouts).sha256_text(),
				"champion":1,"final_score":[32,3,5],"cash":142,"opening_credits":950,"closing_credits":1037 if qualified else 1001,
				"award":{"version":5,"finish":"semifinal" if qualified else "missed","wins":6,"finish_award":78 if qualified else 42,"record_bonus":9,"first_bonus":0,"total":87 if qualified else 51},"payouts":payouts}
			app.installed_dugout_d1_draft.d4_cpu_final_close=receipt
			app.installed_dugout_d1_draft.credits=receipt.closing_credits
			menu.render();await get_tree().process_frame
			need(find_button(menu,"START DYNASTY DRAFT…")!=null and find_button(menu,"START SCRAMBLE DRAFT")==null,"retained D3 title Dynasty route without D4 title")
			need(find_button(menu,"START NEXT STANDARD D4 SEASON")!=null and Store.standard_d4_retry_view_ready(app.installed_dugout_d1_draft),"same-tier D4 CPU loss continuation")
			need(Store.write_installed_standard_d4_retry(app.saved_bytes,app.installed_dugout_d1_draft,null).is_empty(),"unbound D4 retry refused")
			need(app._standard_d4_dynasty_start_ready(app.saved_bytes) and not app._standard_d4_dynasty_start_ready(PackedByteArray([0])),"exact view and stale bytes guard")
			need(Store.write_installed_standard_d4_dynasty_birth(app,app.saved_bytes).is_empty(),"detached CPU Dynasty cannot write")
			app._busy=true
			menu.render();await get_tree().process_frame
			need(find_button(menu,"START DYNASTY DRAFT…")==null,"busy Dynasty hidden")
			app._busy=false
			app.installed_dugout_d1_draft.cash=143
			menu.render();await get_tree().process_frame
			need(find_button(menu,"START DYNASTY DRAFT…")==null,"changed terminal Cash refused")
			need(find_button(menu,"START NEXT STANDARD D4 SEASON")==null,"changed retry Cash refused")
	# A real-shaped managed final loss must also offer same-tier retry.
	for size:Vector2 in [Vector2(1000,650),Vector2(700,400)]:
		root.size=size
		var hash:String="a".repeat(64)
		for title:bool in [false,true]:
			var payout:Dictionary={}
			for club:int in [0,1]:
				var won:bool=(club==0)==title
				payout[str(club)]={"opening_cash":142,"cash":160 if won else 154,
					"reward_event":{"op":"reward","rev":11,"game":32,"win":won},
					"sponsor_close":{"id":"sponsor-game-end:32","rev":12,"op":"sponsor_game_end","game":32}}
			var total:int=250 if title else 123
			var receipt:Dictionary={"version":1,"kind":"common-standard-d4-managed-final-close-v1","tier":4,"ordinal":6,
				"final_sha256":hash,"semifinals_sha256":hash,"season_sha256":hash,"run_sha256":hash,"awards_sha256":hash,
				"champion":0 if title else 1,"title":title,"final_score":[32,5,3],"opening_cash":142,"cash":160 if title else 154,
				"opening_credits":950,"closing_credits":950+total,"award":{"version":5,"finish":"champion" if title else "runner_up","wins":6,"finish_award":216 if title else 114,"record_bonus":9,"first_bonus":25 if title else 0,"total":total},"payouts":payout}
			app.installed_dugout_d1_draft={"state":"standard_d4_postseason_closed","tier":4,"bytes":app.saved_bytes.duplicate(),"cash":receipt.cash,"credits":receipt.closing_credits,"d4_final_close":receipt,"d4_scramble_ready":title}
			menu.render();await get_tree().process_frame
			need((find_button(menu,"START NEXT STANDARD D4 SEASON")!=null)==not title,"only managed runner-up may retry")
			need(find_button(menu,"START DYNASTY DRAFT…")!=null and (find_button(menu,"START SCRAMBLE DRAFT")!=null)==title,"managed title choices preserved")
			need(Store.write_installed_standard_d4_retry(app.saved_bytes,app.installed_dugout_d1_draft,null).is_empty(),"detached managed retry refused")
			receipt.ordinal=ClubCareer.MAX_RUNS
			menu.render();await get_tree().process_frame
			need(find_button(menu,"START NEXT STANDARD D4 SEASON")==null,"D4 max ordinal retry refused")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed save")
	root.queue_free();await get_tree().process_frame;app.free()
	print("EQUIPMENT_MISSED_UI_CONTROLLED checks=",checks," failures=",failures," installed=false")
	get_tree().quit(0 if failures==0 else 1)
