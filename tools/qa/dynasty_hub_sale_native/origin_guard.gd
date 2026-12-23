extends Node
const Birth=preload("res://src/gameplay/season/successor_dynasty_owner_v1/earned_dugout_d2.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
func _ready() -> void:
	if OS.get_environment("WIFFALTRO_DYNASTY_ENGINEERING")!="1" or OS.get_environment("WIFFALTRO_ISOLATED_TEST")!="1" or Store.LeagueAdmission.starter_feature() or FileAccess.file_exists(Store.INSTALLED_PATH) or FileAccess.get_file_as_string("user://qa-dynasty-hub-synthetic-only")!="generated disposable hub QA\n":
		get_tree().quit(5)
		return
	var original:=FileAccess.get_file_as_bytes(Store.PATH)
	var hash:=FileAccess.get_sha256(Store.PATH)
	if original.is_empty() or not Birth.dynasty_draft_from_common_bytes(PackedByteArray(),[]).is_empty() or not Birth.dynasty_draft_from_common_bytes("{}".to_utf8_buffer(),[]).is_empty() or not Birth.dynasty_draft_from_common_bytes(original,[]).is_empty() or FileAccess.get_sha256(Store.PATH)!=hash:
		get_tree().quit(5)
		return
	print("DYNASTY_COMMON_ORIGIN_REJECT_NONORDINARY_PASS")
	get_tree().quit()
