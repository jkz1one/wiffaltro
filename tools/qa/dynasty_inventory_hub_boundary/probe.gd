extends Node
const Owner=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Adapter=preload("res://src/gameplay/season/successor_dynasty_owner_v1/session_adapter.gd")

func _ready() -> void:
	if OS.get_environment("WIFFALTRO_ISOLATED_TEST")!="1" or not OS.get_user_data_dir().contains("/wiffaltro-recovery-fa91964."):
		get_tree().quit(3)
		return
	if FileAccess.file_exists(Store.INSTALLED_PATH) or FileAccess.file_exists(Store.INSTALLED_PATH+".bak"):
		get_tree().quit(3)
		return
	var owner: RefCounted=Owner.create_development(29157)
	if owner==null:
		get_tree().quit(4)
		return
	var season: SeasonState=owner.session
	for i: int in range(4):
		if season.offers().is_empty() or not season.choose_player(season.offers()[0]):
			get_tree().quit(5)
			return
	var original: Dictionary=Adapter.capture("dynasty",season)
	if original.is_empty():
		get_tree().quit(6)
		return
	var sandbox: SeasonState=season.fork_live()
	if sandbox==null:
		get_tree().quit(7)
		return
	var contract_applied: bool=SeasonInventoryRules.enable(sandbox)
	var consistent: bool=contract_applied and SeasonInventoryRules.consistent(sandbox)
	var capture: Dictionary=Adapter.capture("dynasty",sandbox)
	var old_unchanged: bool=ClubCareer.same(original,Adapter.capture("dynasty",season))
	var no_writes: bool=not FileAccess.file_exists(Store.INSTALLED_PATH) and not FileAccess.file_exists(Store.INSTALLED_PATH+".bak")
	print("DYNASTY_INVENTORY_HUB_CONTRACT_BASELINE ",JSON.stringify({"six_club_stock_contract_applied":contract_applied,"stock_contract_consistent":consistent,"successor_capture_accepted":not capture.is_empty(),"old_owner_unchanged":old_unchanged,"no_installed_writes":no_writes}))
	get_tree().quit(0 if old_unchanged and no_writes else 8)
