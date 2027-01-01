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
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed slot")
	print("DYNASTY_STICKY_COMMON_CONTROLLED checks=",checks," failures=",failures," installed=false earned=false")
	get_tree().quit(0 if failures==0 else 1)
