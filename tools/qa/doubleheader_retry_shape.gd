extends Node
# Pure shape regression. No saved career, earned title or gameplay is created.
const Named=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_named_base.gd")
const Archive=preload("res://src/gameplay/season/successor_dynasty_owner_v1/starter_base_archive.gd")

func _value(count: int,tier: int) -> Dictionary:
	var head:=Archive._head(Archive.make_head(1,"dugout"))
	for i: int in range(count):
		head.pages.append(("synthetic-pin-%d"%i).sha256_text())
	head.ordinal=count+1
	var route: String=Named.DOUBLEHEADER_TO_D1 if tier==1 else Named.DOUBLEHEADER_BASE_RETRY
	return {"head":head,"offer":{"route":route,"retry_pages":head.pages.duplicate()}}

func _close(ordinal: int,tier: int,finish: String) -> Dictionary:
	return {"id":"ordinary:%s:%d:close"%["test-lineage".sha256_text(),ordinal],"ordinal":ordinal,
		"reason":"complete","league":"doubleheader","tier":tier,"session_sha256":"test-session".sha256_text(),
		"aggregate_sha256":"test-aggregate".sha256_text(),"aggregate":{},"receipt":{"finish":finish}}

func _ready() -> void:
	var ok: bool=true
	for tier: int in [0,1]:
		for count: int in [3,11]:
			var value:=_value(count,tier)
			for finish: String in ["missed","semifinal","runner_up","champion"]:
				var close:=_close(count+1,tier,finish)
				ok=ok and Named._paired_close_shape(value,close,finish,tier)
				ok=ok and not Named._paired_close_shape(value,_close(count,tier,finish),finish,tier)
				ok=ok and not Named._paired_close_shape(value,close,"unfinished",tier)
				var wrong_id:=close.duplicate()
				wrong_id.id=_close(count,tier,finish).id
				ok=ok and not Named._paired_close_shape(value,wrong_id,finish,tier)
			var wrong_head:=value.duplicate(true)
			wrong_head.head.pages[0]="wrong-pin".sha256_text()
			ok=ok and not Named._paired_close_shape(wrong_head,_close(count+1,tier,"missed"),"missed",tier)
			var missed:=value.duplicate()
			missed.cpu_close=_close(count+1,tier,"missed")
			ok=ok and Named.doubleheader_base_retry_available(missed)==(tier==0)
			var semi:=value.duplicate()
			semi.club_cpu_final={}
			semi.club_close=_close(count+1,tier,"semifinal")
			ok=ok and Named.doubleheader_base_retry_available(semi)==(tier==0)
			ok=ok and not Named.doubleheader_base_retry_available(value)
	var legacy:=_value(2,0)
	legacy.offer={"route":Named.DUGOUT_D1_TO_DOUBLEHEADER,"origin_page_sha256":legacy.head.pages[0],"close_page_sha256":legacy.head.pages[1]}
	ok=ok and Named._paired_close_shape(legacy,_close(3,0,"missed"),"missed")
	ok=ok and Named._cpu_close_shape(_close(3,0,"missed"))
	ok=ok and not Named._cpu_close_shape(_close(12,0,"missed"))
	print("Doubleheader retry close shape (legacy, later ordinal, wrong ordinal/id/pin, retry gates): ",ok)
	get_tree().quit(0 if ok else 1)
