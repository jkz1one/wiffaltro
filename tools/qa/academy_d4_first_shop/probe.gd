extends Node
# Detached check of the authored Academy D4 shop. Read only a known generated QA archive.
const Store = preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Owner = preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner.gd")
const Start = preload("res://src/gameplay/season/successor_live_play_v1/common_start.gd")
const Runtime = preload("res://src/gameplay/season/successor_live_play_v1/runtime.gd")
const Codec = preload("res://src/gameplay/season/successor_live_play_v1/codec.gd")
const ARCHIVE_SHA = "dbbf07f114f9db16f528b0163e209ffd4e3ef6a9f30c50d9123706644da34a99"
const REPORT_SHA = "6e4cece34d3b868f712ac26ee71c2e91ef1343e5929a78e0851d6c14377ac913"

func _ready() -> void:
	_run.call_deferred()

func _ok(value: bool, where: String) -> bool:
	if value: return true
	printerr("ACADEMY_D4_FIRST_SHOP_FAIL ",where)
	get_tree().quit(3)
	return false

func _command(season: SeasonState, action: String, fields: Dictionary={}) -> Dictionary:
	var rev: int=season.build.revision()
	var command: Dictionary={"id":"academy-d2-shop-%d"%rev,"op":action,"rev":rev}
	command.merge(fields)
	return command

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if not _ok(OS.get_environment("WIFFALTRO_ISOLATED_TEST")=="1" and OS.get_user_data_dir().contains("/academy-d4-first-shop.") and args.size()==1 and FileAccess.get_sha256(args[0])==ARCHIVE_SHA,
			"isolated profile and exact generated archive"): return
	if not _ok(not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak"),"no existing Career slots"): return
	print("ACADEMY_D4_FIRST_SHOP_STAGE verified_input")
	var zip:=ZIPReader.new()
	if not _ok(zip.open(args[0])==OK,"archive opens"): return
	var wire: PackedByteArray=zip.read_file("academy-upper-d4-opening-proof-2.variant")
	zip.close()
	# FileAccess.store_var prefixes the object-free Variant with its declared length.
	if not _ok(wire.size()==556604 and wire.decode_u32(0)==wire.size()-4,"bounded engine Variant framing"): return
	var digest:=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(wire)
	if not _ok(digest.finish().hex_encode()==REPORT_SHA,"exact retained managed and two CPU reports"): return
	var evidence: Variant=bytes_to_var(wire.slice(4))
	if not _ok(evidence is Dictionary and Codec.primitive(evidence) and evidence.reports.size()==2,"object-free reports"): return
	print("ACADEMY_D4_FIRST_SHOP_STAGE decoded_reports")
	var owner: RefCounted=Owner.create_ordinary(10909,"academy")
	if not _ok(owner!=null,"original isolated draft context"): return
	var lineage: String=owner.ordinary_state.lineage
	var prior: String=Owner.Common.Life.digest(owner.common.aggregate)
	var projection: Dictionary=Owner.Common.projection(owner)
	var archive:=Store._academy_d2_repeat_payload('{"close":"unearned-upper-physical-test"}'.to_utf8_buffer())
	var basis:=Start.academy_upper_basis(Start.make(50328,lineage,7,6,prior,projection),archive.archive.body_sha256,lineage+":6:close",4)
	var season: SeasonState=Runtime.create_academy_d2_preview(basis)
	if not _ok(season!=null and season.cash()==0,"restored exact D4 seed and draft"): return
	for index: int in range(4):
		if not _ok(season.replay_academy_d2_draft_pick(season.offers()[0]),"exact legal draft offer"): return
	var initial:=Store._academy_d2_draft_frame(archive.archive,basis,season.picks)
	var paid:=Store._academy_d2_opening_frame(initial,evidence,true)
	print("ACADEMY_D4_FIRST_SHOP_STAGE draft_and_opening_frame_ready")
	var result:=Store._replay_academy_d2_progress(paid)
	if not _ok(result.get("paid",false) and result.session.cash()==18 and result.session.results.size()==3 and Store._academy_d2_archive_authority(initial).is_empty(),"exact paid opener remains detached"): return
	print("ACADEMY_D4_FIRST_SHOP_STAGE opening_replayed")
	season=result.session
	var original_scores: Array=season.results.duplicate(true)
	var command:=_command(season,"open")
	var journal:=Store._advance_academy_d2_shop(paid,command)
	if not _ok(not journal.is_empty() and season.apply_academy_d2_shop(command) and season.cash()==18,"open shop free"): return
	var price: int=season.build.pack_price()
	command=_command(season,"pack_open")
	var spoof:=command.duplicate()
	spoof.price=0
	if not _ok(Store._advance_academy_d2_shop(journal,spoof).is_empty(),"refuse caller-supplied price"): return
	journal=Store._advance_academy_d2_shop(journal,command)
	if not _ok(not journal.is_empty() and price>0 and season.apply_academy_d2_shop(command) and season.cash()==18-price and season.build.pack_pending()
			and Store._advance_academy_d2_shop(journal,command).is_empty() and not season.apply_academy_d2_shop(command)
			and season.preview_academy_d2_regular()==null,"buy once and require resolution before next game"): return
	var pack: Dictionary=Store._academy_d1_pack_view(season)
	if not _ok(not pack.options.is_empty(),"eligible authored cards"): return
	var target: Dictionary=pack.options[0].target
	var player_before: Dictionary=season.build._book.player(target.player).duplicate(true)
	command=_command(season,"pack_pick",target)
	journal=Store._advance_academy_d2_shop(journal,command)
	if not _ok(not journal.is_empty() and season.apply_academy_d2_shop(command)
			and not ClubCareer.same(player_before,season.build._book.player(target.player)),"chosen card changes player immediately"): return
	var duplicate:=_command(season,"pack_pick",target)
	if season.build.pack_pending():
		if not _ok(not season.apply_academy_d2_shop(duplicate),"cannot pick the same card twice"): return
		command=_command(season,"pack_skip")
		journal=Store._advance_academy_d2_shop(journal,command)
		if not _ok(not journal.is_empty() and season.apply_academy_d2_shop(command),"optional skip"): return
	print("ACADEMY_D4_FIRST_SHOP_STAGE shop_commands_complete")
	var packed:=Store._native_materialize(journal,true)
	if not _ok(not packed.is_empty(),"journal survives JSON materialization"): return
	var checkpoint_path: String="user://academy-d4-shop-generated-journal.json"
	if not _ok(not FileAccess.file_exists(checkpoint_path),"retain only a new isolated QA checkpoint"): return
	var out:=FileAccess.open(checkpoint_path,FileAccess.WRITE)
	if not _ok(out!=null,"isolated QA checkpoint writable"): return
	out.store_buffer(packed.bytes)
	out.flush()
	var write_ok: bool=out.get_error()==OK
	out.close()
	if not _ok(write_ok and FileAccess.get_file_as_bytes(checkpoint_path)==packed.bytes,"exact QA journal retained before replay"): return
	print("ACADEMY_D4_FIRST_SHOP_CHECKPOINT ",JSON.stringify({"price":price,"cash":season.cash(),"scores":season.results.size(),"upgrade":target.item,"bytes":packed.bytes.size()}))
	var replay:=Store._replay_academy_d2_progress(packed.value)
	print("ACADEMY_D4_FIRST_SHOP_STAGE paid_shop_replayed")
	var reopened: SeasonState=replay.get("session")
	if not _ok(replay.get("paid",false) and reopened!=null and reopened.cash()==18-price and reopened.round_index==1
			and ClubCareer.same(reopened.results,original_scores) and ClubCareer.same(reopened.build.view(),season.build.view())
			and ClubCareer.same(reopened.build._book.player(target.player),season.build._book.player(target.player))
			and reopened.preview_academy_d2_regular()!=null and Store.read_installed_academy_d2_opening_progress(packed.bytes).is_empty()
			and not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak"),
			"three exact scores, debit and upgrade survive detached reopen; next game ready; no installed authority"): return
	print("ACADEMY_D4_FIRST_SHOP_PASS ",JSON.stringify({"price":price,"cash":reopened.cash(),"scores":reopened.results.size(),"upgrade":target.item,"next_fixture":reopened.pending_fixture().get("id"),"installed":false}))
	get_tree().quit(0)
