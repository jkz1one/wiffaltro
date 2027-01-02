extends Node
## Pure title/typed descriptor/refusal test. Fabricated metadata must never
## become an installed Career, title grant or actual Dynasty birth.
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Birth=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_dugout_d2.gd")
const Unlocks=preload("res://src/gameplay/season/league_unlocks.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
var checks:=0
var failures:=0
func need(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("DYNASTY_STICKY_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func image(league:String,tier:int,finish:String,titles:Dictionary)->Dictionary:
	return {"format":Store.Owner.FORMAT,"version":4,"active":"ordinary","dynasty":{},"ordinary":{},
		"ordinary_state":{"status":"closed","proposal":{},"ordinal":7,"last_close":{"league":league,"tier":tier,"ordinal":7,"reason":"complete","receipt":{"finish":finish}}},
		"common":{"aggregate":{"titles":titles.duplicate()},"cursors":{"ordinary":7,"dynasty":0},"sequence":7}}
func head_for(current:Dictionary,version:int)->Dictionary:
	var raw:=JSON.stringify(current).to_utf8_buffer()
	var close:Dictionary=current.ordinary_state.last_close
	var head:Dictionary={"kind":Store.DYNASTY_COMMON_ORIGIN_KIND,"version":version,"league":close.league,"ordinal":7,"pages":[Store.BaseArchive._hash(raw)],"bytes":raw.size()}
	if version==2:head.source_tier=close.tier
	return head
func carrier(head:Dictionary,origin:Dictionary,version:int=7)->Dictionary:
	return {"kind":Store.INSTALLED_DUGOUT_D1_KIND,"version":version,"head":head,"current":{"active":"dynasty",
		"ordinary_origin":origin,"dynasty":{"state":{"picks":[]},"physical":{"pending":{}}}}}
func equipment_image(finish:String,titles:Dictionary)->Dictionary:
	return {"kind":"dynasty-equipment-origin-projection-v1","ordinary":{},"compact_sha256":Store.BaseArchive._hash(PackedByteArray([1])),
		"ordinary_state":{"ordinal":7,"last_close":{"id":"test-close"}},
		"common":{"aggregate":{"titles":titles},"last_fold":{"id":"test-close","side":"ordinary","receipt":{"finish":finish}},"cursors":{"ordinary":7,"dynasty":0},"sequence":7}}
func equipment_checks()->void:
	var fake_pages:Array=[]
	var pins:Array=[]
	for i:int in 7:
		var page:=JSON.stringify({"kind":"fabricated","number":i}).to_utf8_buffer()
		fake_pages.append(page);pins.append(Store.BaseArchive._hash(page))
	for tier:int in [3,4]:
		for finish:String in ["missed","semifinal","runner_up","champion"]:
			var current:=equipment_image(finish,{"equipment:3":true})
			var head:Dictionary={"kind":Store.DYNASTY_EQUIPMENT_ORIGIN_KIND,"version":2,"source_tier":tier,"league":"equipment","ordinal":7,"pages":pins.duplicate(),"bytes":fake_pages.back().size()}
			need(Store._dynasty_equipment_origin_head(head),"valid Equipment v2 descriptor")
			var source:=Store._dynasty_equipment_origin_parts(head,current)
			need(not source.is_empty() and source.tier==3 and source.head.source_tier==tier,"D3 entitlement independent of current finish/tier")
			need(not Store._installed_dugout_d1_parts(carrier(head,current)).is_empty(),"full linked v7 carrier admits v2 shape")
			source["pages"]=fake_pages
			need(Store._dynasty_equipment_origin_replay(source,[]).is_empty(),"fake exact pins refuse strict replay")
			current.common.aggregate.titles={"equipment:2":true}
			need(Store._installed_dugout_d1_parts(carrier(head,current)).is_empty(),"full carrier refuses no D3 title")
			current.common.aggregate.titles={"equipment:3":true}
			head.version=1;head.erase("source_tier")
			need((not Store._installed_dugout_d1_parts(carrier(head,current)).is_empty())==(finish=="champion"),"legacy v1 only current champion")
			head.version=2;head.source_tier=5
			need(not Store._dynasty_equipment_origin_head(head),"invalid tier rejected")
			head.source_tier=tier;head.pages[0]=head.pages[1]
			need(not Store._dynasty_equipment_origin_head(head),"duplicate archive pin refused")
	need(Store.write_installed_equipment_dynasty_birth(null,PackedByteArray()).is_empty(),"unbound Equipment writer refused")
func dugout_d4_checks()->void:
	for ordinal:int in [5,6,7]:
		var raw:=JSON.stringify({"kind":Store.INSTALLED_DUGOUT_D1_KIND,"version":Store.INSTALLED_DUGOUT_D4_CLOSE_VERSION if ordinal==5 else Store.INSTALLED_DUGOUT_D4_RETRY_DRAFT_VERSION}).to_utf8_buffer()
		var pin:=Store.BaseArchive._hash(raw)
		for finish:String in ["missed","semifinal","runner_up","champion"]:
			for title:bool in [false,true]:
				var titles:Dictionary={"dugout:3":true} if title else {"dugout:2":true}
				var head:Dictionary={"kind":Store.DYNASTY_DUGOUT_D4_ORIGIN_KIND,"version":1,"league":"dugout","source_tier":4,"ordinal":ordinal,"pages":[pin],"bytes":raw.size()}
				var current:Dictionary={"kind":"dynasty-dugout-d4-origin-projection-v1","ordinary":{},"source_sha256":pin,
					"ordinary_state":{"ordinal":ordinal,"last_close":{"id":"test-close"}},
					"common":{"aggregate":{"titles":titles},"last_fold":{"id":"test-close","side":"ordinary","ordinal":ordinal,"sequence":ordinal,"receipt":{"finish":finish}},"cursors":{"ordinary":ordinal,"dynasty":0},"sequence":ordinal}}
				var supported:bool=title and finish=="semifinal"
				need(Store._dynasty_dugout_d4_origin_head(head),"exact D4 close descriptor")
				need(Store._dugout_d4_dynasty_close_eligible({"league":"dugout","tier":4,"aggregate":{"titles":titles},"receipt":{"finish":finish}})==supported,"actual supported D4 close title policy")
				need((not Store._installed_dugout_d1_parts(carrier(head,current)).is_empty())==supported,"full linked D4 typed carrier gates title and finish")
				if supported:
					var source:=Store._dynasty_dugout_d4_origin_parts(head,current)
					need(source.tier==3 and source.pin==pin,"D4 source pin and D3 entitlement")
					source.pages=[raw]
					need(Store._dynasty_typed_origin_replay(source,[]).is_empty(),"fabricated exact raw compact close rejected")
					current.source_sha256=Store.BaseArchive._hash(PackedByteArray([8]))
					need(Store._dynasty_dugout_d4_origin_parts(head,current).is_empty(),"changed source pin refused")
					current.source_sha256=pin
					head.source_tier=3
					need(not Store._dynasty_dugout_d4_origin_head(head),"wrong source tier refused")
	need(Store.write_installed_dugout_d4_dynasty_birth(null,PackedByteArray()).is_empty(),"unbound D4 writer refused")
func standard_title_checks()->void:
	for tier:int in [3,4]:
		for ordinal:int in [tier+1,tier+2,7]:
			var raw: PackedByteArray=((Store.INSTALLED_STANDARD_D4_DRAFT if tier==4 else Store.INSTALLED_STANDARD_D3_DRAFT)+JSON.stringify({"version":38 if tier==4 else 21})).to_utf8_buffer()
			var pin:=Store.BaseArchive._hash(raw)
			var score_rows:Array=[]
			for i:int in 33: score_rows.append([])
			for finish:String in ["missed","semifinal","runner_up","champion"]:
				for title:bool in [false,true]:
					var titles:Dictionary={"3":true} if title else {"2":true}
					if tier==4 and finish=="champion":titles["4"]=true
					var head:Dictionary={"kind":Store.DYNASTY_STANDARD_ORIGIN_KIND,"version":1,"league":"standard","source_tier":tier,"ordinal":ordinal,"pages":[pin],"bytes":raw.size()}
					var parked:Dictionary={"kind":"standard-dynasty-parked-v1","tier":tier,"basis":{},"score_proof":{"scores":score_rows},
						"progress_sha256":pin,"physical_sha256":pin,"wallets_sha256":pin,"cash":100,"picks":["a","b","c","d"]}
					var current:Dictionary={"kind":"dynasty-standard-origin-projection-v1","ordinary":parked,"source_sha256":pin,
						"ordinary_state":{"ordinal":ordinal,"last_close":{"id":"test-close"}},
						"common":{"aggregate":{"titles":titles},"last_fold":{"id":"test-close","side":"ordinary","ordinal":ordinal,"sequence":ordinal,"receipt":{"finish":finish}},"cursors":{"ordinary":ordinal,"dynasty":0},"sequence":ordinal}}
					var supported:bool=title and (finish=="champion" or tier==4)
					need(Store._dynasty_standard_origin_head(head),"exact Standard title origin carrier")
					need((not Store._installed_dugout_d1_parts(carrier(head,current)).is_empty())==supported,"Standard supported finish with D3 title")
					if supported:
						var source:=Store._dynasty_standard_origin_parts(head,current)
						source.pages=[raw]
						need(source.tier==3 and source.pin==pin,"correct Standard origin identity")
						need(Store._dynasty_typed_origin_replay(source,[]).is_empty(),"fake Standard raw head cannot earn Dynasty")
						need(not Store._dynasty_origin_ordinary_matches(null,source),"null parked source refused")
						current.source_sha256=Store.BaseArchive._hash(PackedByteArray([8]))
						need(Store._dynasty_standard_origin_parts(head,current).is_empty(),"changed source pin refused")
						current.source_sha256=pin
						if tier==4:
							titles["4"]=finish!="champion"
							need(Store._dynasty_standard_origin_parts(head,current).is_empty(),"false D4 title or missing won title refused")
						head.source_tier=2
						need(not Store._dynasty_standard_origin_head(head),"noneligible source tier refused")
	need(Store._verified_standard_d3_terminal({}).is_empty() and Store._verified_standard_d4_terminal({}).is_empty(),"unverified close refused")
	need(Store._dynasty_standard_parked_image(SeasonState.new(),3).is_empty() and Store._dynasty_standard_parked_image(SeasonState.new(),4).is_empty(),"nonterminal Standard state refused")
	need(Store.write_installed_standard_d3_dynasty_birth(null,PackedByteArray()).is_empty() and Store.write_installed_standard_d4_dynasty_birth(null,PackedByteArray()).is_empty(),"unbound Standard writer refused")
	var progress: Script=preload("res://src/gameplay/season/successor_dynasty_owner_v1/common_progress.gd")
	need(progress._standard_d4_final_paid_wallet({"32":true},0),"paid winning final")
	need(progress._standard_d4_final_paid_wallet({"32":false},1),"paid losing final")
	need(not progress._standard_d4_final_paid_wallet({"32":true},1),"misstated losing final refused")
	need(not progress._standard_d4_final_paid_wallet({"32":false},0),"misstated winning final refused")
	need(not progress._standard_d4_final_paid_wallet({},1),"missing loss reward refused")
	need(not progress._standard_d4_final_paid_wallet({"32":"false"},1),"nonboolean reward refused")
	need(progress.fold_installed_standard_d4_final({},SeasonState.new(),"test",5).is_empty(),"unverified Standard D4 fold refused")
func exercise()->void:
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","gameplay signature unchanged")
	for league:String in Unlocks.IDS:
		if league=="dynasty":continue
		for tier:int in [0,3,4]:
			for finish:String in ["missed","semifinal","runner_up","champion"]:
				var current:=image(league,tier,finish,{"sponsorship:3":true})
				var head:=head_for(current,2)
				need(Store._dynasty_common_origin_head(head),"exact v2 source tier")
				var parts:=Store._dynasty_common_origin_parts(head,current)
				need(not parts.is_empty() and parts.tier==3 and parts.head.source_tier==tier,"historic title retained across subsequent close "+league+str(tier)+finish)
				need(not Store._installed_dugout_d1_parts(carrier(head,current)).is_empty(),"full linked v7 carrier admits Common v2")
				current.common.aggregate.titles={"sponsorship:2":true}
				need(Store._dynasty_common_origin_parts(head,current).is_empty(),"no D3 title refuses")
				if tier!=3:
					head.source_tier=3
					need(Store._dynasty_common_origin_parts(head,image(league,tier,finish,{"sponsorship:3":true})).is_empty(),"wrong source tier refuses")
	for finish:String in ["missed","semifinal","runner_up","champion"]:
		var current:=image("sponsorship",3,finish,{"sponsorship:3":true})
		var head:=head_for(current,1)
		need((not Store._dynasty_common_origin_parts(head,current).is_empty())==(finish=="champion"),"legacy v1 exact current-champion shape retained")
	var fake:=image("sponsorship",4,"missed",{"sponsorship:3":true})
	var h:=head_for(fake,2)
	var bytes:=JSON.stringify(fake).to_utf8_buffer()
	need(not Store._dynasty_common_origin_parts(h,fake).is_empty(),"structurally admissible descriptor only")
	need(Store._dynasty_common_origin_replay({"head":h,"current":fake,"pages":[bytes]},[]).is_empty(),"exact fabricated bytes still refuse strict owner replay")
	need(Birth.dynasty_draft_from_common_bytes(bytes,[]).is_empty(),"fabricated title does not create Dynasty")
	need(not Store.installed_common_dynasty_available(null) and Store.write_installed_common_dynasty_birth(null,bytes).is_empty(),"unbound installed writer refuses")
	var wrong:=h.duplicate();wrong.pages=[]
	need(not Store._dynasty_common_origin_head(wrong),"missing source pin refused")
	wrong=h.duplicate();wrong.source_tier=5
	need(not Store._dynasty_common_origin_head(wrong),"nonexistent source tier refused")
	fake.ordinary_state.last_close.reason="abandoned"
	need(Store._dynasty_common_origin_parts(h,fake).is_empty(),"abandoned season not admitted")
	equipment_checks()
	dugout_d4_checks()
	standard_title_checks()
	var hash:String="a".repeat(64)
	var close:Dictionary={"version":1,"kind":"standard-d3-qualified-loss-career-close-v1","ordinal":5,"champion":2,
		"final_score":[32,3,5],"final_sha256":hash,"semifinals_sha256":hash,"run_sha256":hash,"cash":142,
		"opening_credits":950,"closing_credits":1033,"award":{"version":4,"finish":"semifinal","wins":6,"finish_award":74,"record_bonus":9,"first_bonus":0,"total":83}}
	need(Store.standard_d3_cpu_close_valid(close) and not Store.standard_d3_missed_close_valid(close),"distinct qualified CPU close certificate")
	for invalid:Dictionary in [{"champion":0},{"closing_credits":1034},{"final_score":[32,3,3]},{"final_sha256":"invalid"},{"kind":"forged"}]:
		var edited:=close.duplicate(true);edited.merge(invalid,true)
		need(not Store.standard_d3_cpu_close_valid(edited),"invalid qualified close refused")
	for invalid:Dictionary in [{"finish":"champion"},{"finish_award":40},{"record_bonus":10},{"first_bonus":1},{"total":84}]:
		var edited:=close.duplicate(true);edited.award.merge(invalid,true)
		need(not Store.standard_d3_cpu_close_valid(edited),"invalid qualified award refused")
	var reward:Dictionary={}
	for club:int in [0,1,2,3]:
		reward[str(club)]={"fixture":30 if club<2 else 31,"win":club in [1,2],"opening_cash":130,"closing_cash":142,"reward_event":{"op":"reward","game":30 if club<2 else 31,"win":club in [1,2]}}
	var paid:Dictionary={"version":1,"kind":"standard-d3-qualified-semifinals-paid-v1","evidence_sha256":hash,"projection_sha256":hash,"cash":142,"credits":950,
		"scores":[[30,3,5],[31,3,5]],"rewards":reward,"final_fixture":{"id":32,"round":11,"home":2,"away":1,"neutral":true}}
	var contract:Script=preload("res://src/gameplay/season/successor_dynasty_owner_v1/standard_d1_transition.gd")
	close.semifinals_sha256=contract._slot_text(paid).sha256_text()
	var row:Dictionary={"qualified_semifinal_settlement":paid,"qualified_cpu_final_page":{"source_sha256":hash},"qualified_cpu_final_close":close}
	need(Store._standard_d3_qualified_loss_close_bound(row),"exact close shape linked to paid semifinal and final report")
	need(Store._standard_d3_retry_close(row)==close,"qualified close feeds retry")
	for invalid:Dictionary in [{"champion":1},{"cash":143},{"semifinals_sha256":hash},{"final_sha256":"b".repeat(64)}]:
		var edited:=row.duplicate(true);edited.qualified_cpu_final_close.merge(invalid,true)
		need(not Store._standard_d3_qualified_loss_close_bound(edited),"changed paid prefix or final refused")
	var edited:=row.duplicate(true);edited.qualified_semifinal_settlement.final_fixture.home=0
	need(not Store._standard_d3_qualified_loss_close_bound(edited),"managed final refused")
	var api:Script=load(Store.STANDARD_D1_SETTLEMENT_PATH)
	need(api.prepare_d3_qualified_grand_ii({},[],{}).is_empty() and api.project_d3_qualified_cpu_close({},[],{},{}).is_empty(),"no fabricated native final")
	var common:Script=preload("res://src/gameplay/season/successor_dynasty_owner_v1/common_progress.gd")
	need(common.fold_installed_standard_d3_qualified_loss({},SeasonState.new(),"test",5).is_empty(),"no fabricated career fold")

	# A managed final can lose without a D3 title. Its receipt is distinct
	# from the CPU-only close and must bind the real paid semifinal and final.
	var managed_paid:=paid.duplicate(true)
	managed_paid.final_fixture.home=0
	var managed_close:Dictionary={"version":1,"kind":"common-standard-d3-managed-final-close-v1","tier":3,"ordinal":5,
		"final_sha256":hash,"semifinals_sha256":contract._slot_text(managed_paid).sha256_text(),"season_sha256":hash,"run_sha256":hash,
		"awards_sha256":hash,"champion":1,"title":false,"final_score":[32,5,3],"opening_cash":142,"cash":150,"opening_credits":950,
		"closing_credits":1068,"award":{"version":4,"finish":"runner_up","wins":6,"finish_award":109,"record_bonus":9,"first_bonus":0,"total":118},"unlocked_tier":3}
	var managed_row:Dictionary={"qualified_semifinal_settlement":managed_paid,"qualified_managed_final_page":{"source_sha256":hash},"qualified_managed_final_close":managed_close}
	need(Store.standard_d3_final_close_valid(managed_close) and Store._standard_d3_final_close_bound(managed_row),"managed runner-up receipt")
	need(Store._standard_d3_retry_close(managed_row)==managed_close,"managed runner-up feeds same tier")
	for invalid:Dictionary in [{"champion":2},{"cash":100},{"opening_cash":143},{"opening_credits":951},{"semifinals_sha256":hash},{"final_sha256":"b".repeat(64)},{"unlocked_tier":4},{"title":true},{"closing_credits":1069}]:
		var bad:=managed_row.duplicate(true);bad.qualified_managed_final_close.merge(invalid,true)
		need(Store._standard_d3_retry_close(bad).is_empty(),"changed managed receipt refused")
	var champ:=managed_row.duplicate(true)
	champ.qualified_managed_final_close.merge({"champion":0,"title":true,"unlocked_tier":4,"final_score":[32,3,5],"closing_credits":1191,"award":{"version":4,"finish":"champion","wins":6,"finish_award":207,"record_bonus":9,"first_bonus":25,"total":241}},true)
	need(Store._standard_d3_final_close_bound(champ) and Store._standard_d3_retry_close(champ).is_empty(),"champion promotion not replaced")
	var cpu:=managed_row.duplicate(true);cpu.qualified_semifinal_settlement.final_fixture.home=2
	cpu.qualified_managed_final_close.semifinals_sha256=contract._slot_text(cpu.qualified_semifinal_settlement).sha256_text()
	need(Store._standard_d3_retry_close(cpu).is_empty(),"CPU pair cannot masquerade as managed runner-up")
	need(common.fold_installed_standard_d3_final({},SeasonState.new(),"test",5).is_empty(),"unverified managed fold refused")
	need(common.fold_installed_standard_d3_champion({},SeasonState.new(),"test",5).is_empty(),"champion wrapper still strict")
	# Real detached D4 sponsor bank: a reward with pending sponsor closure
	# must not enter either CPU-only postseason projection. No save write.
	var build_api:Script=load("res://src/gameplay/season/successor_league_general_v2/build.gd")
	var build:SeasonBuild=build_api.new(47)
	need(build.enable_successor_pitch_catalog() and build.enable_d4_sponsors(),"actual authored D4 economy")
	need(api._upper_sponsor_scope(build,4) and not api._upper_sponsor_scope(build,3),"D4 sponsor scope distinct")
	var reward_result:Dictionary=build._bank.commit({"id":"qa-reward:0","rev":build._bank.revision(),"op":"reward","game":0,"win":false})
	need(reward_result.get("ok",false) and not api._upper_sponsor_scope(build,4),"D4 reward without sponsor close refused")
	var sponsor_end:Dictionary=build._bank.commit({"id":"qa-sponsor-end:0","rev":build._bank.revision(),"op":"sponsor_game_end","game":0})
	need(sponsor_end.get("ok",false) and api._upper_sponsor_scope(build,4),"actual sponsor close restores admission")
	need(api._d4_semifinal_closes(build).size()==1,"exact sponsor close evidence")
	var d3:SeasonBuild=build_api.new(48)
	need(d3.enable_successor_pitch_catalog() and d3.enable_d3_sponsors() and api._upper_sponsor_scope(d3,3) and not api._upper_sponsor_scope(d3,4),"old D3 economy preserved")
	need(api.prepare_d4_missed_semifinals(null,{}).is_empty(),"no D4 seeded witness refused")
	need(api.project_d4_missed_semifinals(null,{},[{},{}]).is_empty(),"fabricated D4 semifinals refused")
	need(api.prepare_d4_missed_grand_iii(null,{},[],[],{}).is_empty(),"missing D4 paid prefix refused")
	need(api.project_d4_missed_career_close(null,{},[],[],{},{}).is_empty(),"unverified D4 CPU close refused")
	need(api.prepare_d4_qualified_grand_iii({},[],{},{}).is_empty(),"missing qualified D4 witnesses refused")
	need(api.project_d4_qualified_cpu_close({},[],{},{},{}).is_empty(),"unverified D4 qualified close refused")
	# No installed save: distinct D4 journal references are structural
	# admission only, and cannot stand in for actual physical reports.
	var seed:Dictionary={"playoff_seeds":[1,2,3,4],"semifinals":[{"id":30,"round":10,"home":1,"away":4},{"id":31,"round":10,"home":2,"away":3}]}
	var r1:Dictionary=contract.retry_page("detached structural probe one".to_utf8_buffer())
	var r2:Dictionary=contract.retry_page("detached structural probe two".to_utf8_buffer())
	need(Store.standard_d4_missed_semifinal_refs_valid(seed,[r1]) and Store.standard_d4_missed_semifinal_refs_valid(seed,[r1,r2]),"D4 missed ordered refs shape")
	need(not Store.standard_d4_missed_semifinal_refs_valid(seed,[r1,r1]),"duplicate D4 report refused")
	need(not Store.standard_d4_missed_semifinal_refs_valid(seed,[r1],[r1.source_sha256]),"prior paid page reuse refused")
	need(not Store.standard_d4_missed_semifinal_refs_valid(seed,[r1,r2,r1]),"extra semifinal refused")
	need(not Store.standard_d4_missed_semifinal_refs_valid(seed,[{}]),"malformed reference refused")
	var qualified_seed:=seed.duplicate(true);qualified_seed.playoff_seeds[0]=0;qualified_seed.semifinals[0].home=0
	need(not Store.standard_d4_missed_semifinal_refs_valid(qualified_seed,[r1]),"qualified club cannot enter missed lane")
	need(Store.installed_standard_d4_semifinal_cpu_plan(PackedByteArray()).is_empty(),"unbound D4 worker refused")
	var r3:Dictionary=contract.retry_page("detached structural probe final".to_utf8_buffer())
	var missed_final:Dictionary={"round_ten_settlement":seed,"missed_semifinal_pages":[r1,r2],"cpu_final_page":r3}
	need(Store.standard_d4_cpu_final_ref_valid(missed_final,[r1.source_sha256,r2.source_sha256]),"both missed CPU semifinals precede final reference")
	var half:=missed_final.duplicate(true);half.missed_semifinal_pages=[r1]
	need(not Store.standard_d4_cpu_final_ref_valid(half),"incomplete missed bracket refused")
	var dupe:=missed_final.duplicate(true);dupe.cpu_final_page=r1
	need(not Store.standard_d4_cpu_final_ref_valid(dupe,[r1.source_sha256,r2.source_sha256]),"duplicate final page refused")
	var mixed:=missed_final.duplicate(true);mixed.final_page=r3
	need(not Store.standard_d4_cpu_final_ref_valid(mixed),"managed and CPU finals cannot coexist")
	var d4_paid:=paid.duplicate(true);d4_paid.kind="standard-d4-qualified-semifinals-paid-v1"
	for reward_row:Dictionary in d4_paid.rewards.values():
		reward_row.reward_event.rev=1
		reward_row.sponsor_close={"id":"sponsor-game-end:%d"%int(reward_row.fixture),"rev":2,"op":"sponsor_game_end","game":reward_row.fixture}
	var qfinal:Dictionary={"semifinal_settlement":d4_paid,"cpu_final_page":r3}
	need(Store.standard_d4_cpu_final_ref_valid(qfinal),"qualified loss allows CPU final shape")
	qfinal.semifinal_settlement.final_fixture.home=0
	need(not Store.standard_d4_cpu_final_ref_valid(qfinal),"qualified managed final rejected from CPU lane")
	var runner:Script=load(Store.INSTALLED_PHYSICAL_CHILD)
	var job:Dictionary={"lane":runner.STANDARD_D4_CPU_FINAL,"fixture":"32","nonce":"a".repeat(64),"revision":"b".repeat(64),"request":"c".repeat(64)}
	need(runner._valid(job),"actual runner admits D4 Grand III final 32 only")
	job.fixture="31";need(not runner._valid(job),"wrong fixture refused")
	need(Store.installed_standard_d4_cpu_final_plan(PackedByteArray()).is_empty(),"unbound CPU final plan refused")
	# Detached D4 CPU final receipt binds actual final pair, closed sponsor
	# events, exact semifinal refs and record. This is not a saved season.
	var payouts:Dictionary={}
	for club:int in [1,2]:
		payouts[str(club)]={"opening_cash":142,"cash":154 if club==2 else 160,
			"reward_event":{"op":"reward","rev":11,"game":32,"win":club==1},
			"sponsor_close":{"id":"sponsor-game-end:32","rev":12,"op":"sponsor_game_end","game":32}}
	seed.regular_results=[]
	for i:int in range(30):
		seed.regular_results.append([i,0 if i%3==0 else 1,2,5 if i<18 else 2,2 if i<18 else 5])
	seed.cash=142
	var cpu_head:Dictionary={"round_ten_settlement":seed,"offer":{"credits":950,"basis":{"ordinal":6}},"missed_semifinal_pages":[r1,r2],"cpu_final_page":r3}
	var cpu_close:Dictionary={"version":1,"kind":"common-standard-d4-cpu-final-close-v1","tier":4,"ordinal":6,"qualified":false,
		"final_fixture":{"id":32,"round":11,"home":1,"away":2,"neutral":true},"semifinal_scores":[[30,2,5],[31,2,5]],
		"final_sha256":r3.source_sha256,"semifinals_sha256":Store._d4_cpu_semifinals_pin(cpu_head,false),"season_sha256":hash,"run_sha256":hash,
		"awards_sha256":contract._slot_text(payouts).sha256_text(),"champion":1,"final_score":[32,3,5],"cash":142,"opening_credits":950,
		"closing_credits":1001,"award":{"version":5,"finish":"missed","wins":6,"finish_award":42,"record_bonus":9,"first_bonus":0,"total":51},"payouts":payouts}
	cpu_head.cpu_final_close=cpu_close
	need(Store.standard_d4_cpu_final_close_valid(cpu_close) and Store.standard_d4_any_final_close_valid(cpu_close) and Store._d4_cpu_final_close_bound(cpu_head),"exact missed D4 CPU close shape")
	for bad_fields:Dictionary in [{"cash":143},{"opening_credits":951},{"ordinal":7},{"final_sha256":hash},{"semifinals_sha256":hash},{"champion":0},{"closing_credits":1002},{"qualified":true}]:
		var changed:=cpu_head.duplicate(true);changed.cpu_final_close.merge(bad_fields,true)
		need(not Store._d4_cpu_final_close_bound(changed),"changed D4 CPU close refused")
	var wrong_pair:=cpu_head.duplicate(true);wrong_pair.cpu_final_close.semifinal_scores[0]=[30,5,2]
	need(not Store._d4_cpu_final_close_bound(wrong_pair),"fake missed semifinal winner refused")
	var wrong_reward:=cpu_head.duplicate(true);wrong_reward.cpu_final_close.payouts["1"].reward_event.win=false
	wrong_reward.cpu_final_close.awards_sha256=contract._slot_text(wrong_reward.cpu_final_close.payouts).sha256_text()
	need(not Store._d4_cpu_final_close_bound(wrong_reward),"false final reward refused")
	var wrong_sponsor:=cpu_head.duplicate(true);wrong_sponsor.cpu_final_close.payouts["1"].sponsor_close.rev=11
	wrong_sponsor.cpu_final_close.awards_sha256=contract._slot_text(wrong_sponsor.cpu_final_close.payouts).sha256_text()
	need(not Store._d4_cpu_final_close_bound(wrong_sponsor),"unclosed final sponsor reward refused")
	var qpaid:=d4_paid.duplicate(true);qpaid.final_fixture=cpu_close.final_fixture.duplicate(true);qpaid.scores=cpu_close.semifinal_scores
	var qhead:Dictionary={"round_ten_settlement":seed,"offer":cpu_head.offer,"semifinal_settlement":qpaid,"cpu_final_page":r3}
	var qclose:=cpu_close.duplicate(true);qclose.qualified=true;qclose.semifinals_sha256=Store._d4_cpu_semifinals_pin(qhead,true)
	qclose.award.merge({"finish":"semifinal","finish_award":78,"total":87},true);qclose.closing_credits=1037
	qhead.cpu_final_close=qclose
	need(Store._d4_cpu_final_close_bound(qhead),"qualified D4 loss close receipt and sponsor cash prefix")
	qhead.cpu_final_close.cash=143
	need(not Store._d4_cpu_final_close_bound(qhead),"qualified cash cannot be paid again")
	# Deliberately detached score headers only; native physical evidence
	# remains mandatory in the preceding runner/settlement path.
	for qualified:bool in [false,true]:
		var terminal:=SeasonState.new()
		terminal.phase=SeasonState.Phase.COMPLETE
		terminal.champion=1
		terminal.playoff_seeds.assign([0,1,2,3] if qualified else [1,2,3,4])
		var prefix:=SeasonPhysicalFixtures.new()
		for i:int in range(33):
			var managed:bool=(i<30 and i%3==0) or (qualified and i==30)
			var header:Dictionary={"id":i,"round":10 if i in [30,31] else 11 if i==32 else floori(i/3.0),"away":0 if managed else 2,"home":1,"away_runs":2,"home_runs":5,"neutral":i==32}
			terminal.results.append(header)
			if managed: terminal.player_results.append(header)
			elif i!=32: prefix.reports.append({"fixture":i,"report":{"away_runs":2,"home_runs":5}})
		prefix.cursor=prefix.reports.size()
		var preserved:SeasonPhysicalFixtures=api._d4_cpu_postseason_witnesses(terminal,prefix,qualified)
		need(preserved!=null and preserved.cursor==(22 if qualified else 23) and preserved.reports[-1].fixture==32,"entire exact detached CPU prefix plus final")
		need(preserved!=null and prefix.cursor==(21 if qualified else 22),"source witness prefix unchanged")
		prefix.reports[0].report.away_runs=9
		need(api._d4_cpu_postseason_witnesses(terminal,prefix,qualified)==null,"changed CPU header refused")
		prefix.reports[0].report.away_runs=2
		terminal.results[-1].away=0
		need(api._d4_cpu_postseason_witnesses(terminal,prefix,qualified)==null,"player final cannot masquerade as CPU")
	need(common.fold_installed_standard_d4_cpu_loss({},SeasonState.new(),"test",6).is_empty(),"unverified D4 CPU Common fold refused")
	need(Store.standard_d4_parked_witness_count(12,true,0)==21 and Store.standard_d4_parked_witness_count(12,true,1)==21,"original managed parked witness count")
	need(Store.standard_d4_parked_witness_count(11,true,1)==22 and Store.standard_d4_parked_witness_count(10,false,1)==23,"CPU loss exact parked witness counts")
	need(Store.standard_d4_parked_witness_count(11,true,0)<0 and Store.standard_d4_parked_witness_count(10,false,0)<0,"CPU-only cannot claim player title")
	need(Store.standard_d4_parked_witness_count(10,true,1)<0 and Store.standard_d4_parked_witness_count(11,false,1)<0,"wrong qualifying group refused")
	need(Store._standard_d4_cpu_terminal_from_verified(cpu_head,{},{}).is_empty(),"unverified CPU terminal cannot fold or start Dynasty")
	var cpu_view:Dictionary={"state":"standard_d4_cpu_postseason_closed","d4_cpu_final_close":cpu_close,"credits":1001,"cash":142}
	need(Store.standard_d4_dynasty_view_ready(cpu_view),"valid CPU close exposes retained title route")
	cpu_view.credits=1002
	need(not Store.standard_d4_dynasty_view_ready(cpu_view),"different carried credits refused")
	# Use the real detached authoring API to form a v2 empty draft and
	# exact archive binding. This structure never authenticates prior wins.
	var owner:RefCounted=Store.Owner.create_ordinary(10909,"academy")
	need(owner!=null,"real detached base projection")
	if owner!=null:
		var lineage:String=owner.ordinary_state.lineage
		var projection:Dictionary=Store.Owner.Common.projection(owner)
		var core:Script=load("res://src/gameplay/season/successor_live_play_v1/standard_d2_draft.gd")
		var profile:Script=preload("res://src/gameplay/season/dynasty_standard_replay.gd")
		var old_basis:Dictionary=contract.Start.make(contract.retry_seed(lineage,6),lineage,6,5,hash,projection)
		var next_basis:Dictionary=contract.Start.make(contract.retry_seed(lineage,7),lineage,7,6,hash,projection)
		var v1:Dictionary={"kind":"earned-standard-d4-offer-v1","version":1,"source_slot_sha256":hash,"source_run_sha256":hash,
			"source_close":lineage+":5:close","credits":950,"title":"3","profile":profile.profile(4),"basis":old_basis}
		need(Store.standard_d4_offer_valid(v1),"old D4 v1 shape retained")
		var closed_cpu:=cpu_head.duplicate(true)
		closed_cpu.version=38
		closed_cpu.offer=v1
		var retry_proof:Dictionary={"basis":next_basis,"aggregate":{"currency":1001},"source_close":lineage+":6:close",
			"source_run_sha256":cpu_close.run_sha256,"source_slot_sha256":contract._slot_text(closed_cpu).sha256_text()}
		var v2:=Store._standard_d4_retry_offer(retry_proof)
		need(Store.standard_d4_retry_plan_valid(v2) and Store._standard_d4_retry_bound(v2,closed_cpu),"D4 v2 exact missed close binding")
		if not v2.is_empty():
			var draft:Dictionary=core.d4_draft_view(v2,[])
			need(not draft.is_empty() and draft.get("cash")==0 and draft.get("credits")==1001 and draft.get("picks",[]).is_empty(),"real detached D4 v2 draft zero Cash and retained Credits")
			for altered:Dictionary in [{"credits":1002},{"source_run_sha256":"b".repeat(64)},{"source_slot_sha256":"b".repeat(64)},{"title":"4"},{"version":1}]:
				var bad:=v2.duplicate(true);bad.merge(altered,true)
				need(not Store._standard_d4_retry_bound(bad,closed_cpu),"altered D4 retry binding refused")
			var fake_head:Dictionary={"offer":v2,"archive":r3}
			need(Store._standard_d4_verified_carry(fake_head).is_empty(),"nonexistent archive prevents earned retry")
			var closed_qualified:=qhead.duplicate(true)
			closed_qualified.version=38
			closed_qualified.offer=v1
			closed_qualified.cpu_final_close.cash=142
			retry_proof.aggregate.currency=1037
			retry_proof.source_slot_sha256=contract._slot_text(closed_qualified).sha256_text()
			var qualified_offer:=Store._standard_d4_retry_offer(retry_proof)
			need(Store._standard_d4_retry_bound(qualified_offer,closed_qualified),"qualified loss retains exact paid close")
		need(Store._project_standard_d4_retry_from(closed_cpu,{}).is_empty(),"unverified current Career cannot retry")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed slot")
	print("DYNASTY_STICKY_TITLE_CONTROLLED checks=",checks," failures=",failures," installed=false earned=false")
	get_tree().quit(0 if failures==0 else 1)
