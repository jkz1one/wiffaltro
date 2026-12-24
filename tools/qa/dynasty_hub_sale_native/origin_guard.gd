extends Node
const Birth=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_dugout_d2.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Reader=preload("res://src/gameplay/season/successor_dynasty_owner_v1/installed_dugout_d1_reader.gd")
const App=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
func _ready() -> void:
	if OS.get_environment("WIFFALTRO_DYNASTY_ENGINEERING")!="1" or OS.get_environment("WIFFALTRO_ISOLATED_TEST")!="1" or Store.LeagueAdmission.starter_feature() or FileAccess.file_exists(Store.INSTALLED_PATH) or FileAccess.get_file_as_string("user://qa-dynasty-hub-synthetic-only")!="generated disposable hub QA\n":
		get_tree().quit(5)
		return
	var original:=FileAccess.get_file_as_bytes(Store.PATH)
	var hash:=FileAccess.get_sha256(Store.PATH)
	if original.is_empty() or not Birth.dynasty_draft_from_common_bytes(PackedByteArray(),[]).is_empty() or not Birth.dynasty_draft_from_common_bytes("{}".to_utf8_buffer(),[]).is_empty() or not Birth.dynasty_draft_from_common_bytes(original,[]).is_empty() or FileAccess.get_sha256(Store.PATH)!=hash:
		get_tree().quit(5)
		return
	# Cursor math only: these vectors do not supply a title, receipt or save.
	for ordinary: int in [4,5,8,ClubCareer.MAX_RUNS]:
		for dynasty: int in [0,1,2,3,ClubCareer.MAX_RUNS]:
			var account: Dictionary={"cursors":{"ordinary":ordinary,"dynasty":dynasty},"sequence":ordinary+dynasty}
			var hydrated: Variant=JSON.parse_string(JSON.stringify(account))
			if not Store._earned_dynasty_common_cursor(account,ordinary,dynasty) or not Store._earned_dynasty_common_cursor(hydrated,float(ordinary),dynasty) or Store._earned_dynasty_common_cursor(account,ordinary+1,dynasty) or Store._earned_dynasty_common_cursor(account,ordinary,dynasty+1):
				get_tree().quit(5)
				return
	if Store._earned_dynasty_common_cursor({"cursors":{"ordinary":3,"dynasty":0},"sequence":3},3,0) or Store._earned_dynasty_common_cursor({"cursors":{"ordinary":5,"dynasty":1},"sequence":99},5,1) or Store._earned_dynasty_common_cursor(null,5,1):
		get_tree().quit(5)
		return
	print("DYNASTY_COMMON_ORIGIN_REJECT_NONORDINARY_PASS")
	print("DYNASTY_COMMON_CURSOR_RETRY_PARITY_PASS")
	# Structural descriptor only, deliberately points at a real development
	# Dynasty save, which is NOT a qualified ordinary source.
	var head: Dictionary={"kind":Store.DYNASTY_COMMON_ORIGIN_KIND,"version":1,"league":"sponsorship","ordinal":4,"pages":[hash],"bytes":original.size()}
	var loaded: Variant=JSON.parse_string(original.get_string_from_utf8())
	if not Store._dynasty_common_origin_head(head) or not Store._dynasty_common_origin_parts(head,loaded).is_empty() or not Store._dynasty_common_origin_replay({"head":head,"current":loaded,"pages":[original]},[]).is_empty():
		get_tree().quit(5)
		return
	var broken:=head.duplicate()
	broken.pages=[]
	if Store._dynasty_common_origin_head(broken) or Reader._split_shape({"head":head}):
		get_tree().quit(5)
		return
	print("DYNASTY_TYPED_ORIGIN_NONORDINARY_REFUSAL_PASS")
	if not App.INSTALLED_COMMON_DYNASTY_ENABLED or Store.installed_common_dynasty_available(null) or not Store.write_installed_common_dynasty_birth(null,original).is_empty() or FileAccess.get_sha256(Store.PATH)!=hash:
		get_tree().quit(5)
		return
	print("DYNASTY_COMMON_ENABLED_WRITER_UNBOUND_REFUSAL_PASS")
	if not Birth.dynasty_draft_from_equipment_verified(loaded,null,{},[]).is_empty() or FileAccess.get_sha256(Store.PATH)!=hash:
		get_tree().quit(5)
		return
	print("DYNASTY_EQUIPMENT_ORIGIN_UNPROVEN_REFUSAL_PASS")
	# Digest-list shape only: no title claims are supplied.
	var pins: Array=[]
	for i: int in 7: pins.append(("qa-digest:%d"%i).sha256_text())
	var equipment_head: Dictionary={"kind":Store.DYNASTY_EQUIPMENT_ORIGIN_KIND,"version":1,"league":"equipment","ordinal":7,"pages":pins,"bytes":original.size()}
	if not Store._dynasty_equipment_origin_head(equipment_head) or not Store._dynasty_equipment_origin_parts(equipment_head,loaded).is_empty() or not Store._dynasty_equipment_origin_replay({"head":equipment_head,"current":loaded,"pages":[original]},[]).is_empty():
		get_tree().quit(5)
		return
	equipment_head.pages[1]=equipment_head.pages[0]
	if Store._dynasty_equipment_origin_head(equipment_head):
		get_tree().quit(5)
		return
	print("DYNASTY_EQUIPMENT_TYPED_ORIGIN_REFUSAL_PASS")
	if not App.INSTALLED_EQUIPMENT_DYNASTY_ENABLED or not Store.write_installed_equipment_dynasty_birth(null,original).is_empty() or FileAccess.get_sha256(Store.PATH)!=hash:
		get_tree().quit(5)
		return
	print("DYNASTY_EQUIPMENT_CANDIDATE_WRITER_UNBOUND_REFUSAL_PASS")
	get_tree().quit()
