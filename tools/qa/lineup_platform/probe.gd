extends Node
## Native feature combination is a pure shape gate, not save admission.
const Codec=preload("res://src/gameplay/season/successor_live_play_v1/codec.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Adapter=preload("res://src/gameplay/season/successor_dynasty_owner_v1/session_adapter.gd")
const Catalog=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("LINEUP_PLATFORM_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	need(Codec._forward_lineup_platform("Linux",true,false,true,false),"original Linux Forward profile")
	need(Codec._forward_lineup_platform("macOS",false,true,true,false),"native Mac Forward profile")
	need(not Codec._forward_lineup_platform("macOS",true,false,true,false),"wrong platform flag")
	need(not Codec._forward_lineup_platform("macOS",false,true,false,false),"legacy disabled")
	need(not Codec._forward_lineup_platform("macOS",true,true,true,false),"conflicting role flags refused")
	need(not Codec._forward_lineup_platform("macOS",false,true,true,true),"editor not admitted")
	need(not Codec._installed_forward_lineup_platform(),"actual headless non-installed process remains refused")
	var owner: RefCounted=Store.Owner.create_ordinary(7741,"standard")
	if owner==null:need(false,"actual detached standard");get_tree().quit(1);return
	need(Codec._standard_lineup_shape(owner.session),"original first Standard shape")
	need(not Codec.installed_forward_standard_lineup(owner.session),"shape alone cannot authorize non-installed process")
	owner.session.league_live=true
	need(not Codec._standard_lineup_shape(owner.session),"named lease not substituted for Standard")
	owner.session.league_live=false
	for i: int in range(4):need(owner.session.choose_player(owner.session.offers()[0]),"actual detached Standard draft")
	need(Adapter._first_installed_cash_matches(owner.session),"original complete journal and Cash consistent")
	var old_cash: int=owner.session.build._bank.cash()
	owner.session.build._bank._state.cash=old_cash+1
	need(not Adapter._first_installed_cash_matches(owner.session),"changed unearned Cash refused")
	owner.session.build._bank._state.cash=old_cash
	need(Catalog.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","exact game identity unchanged")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed save")
	print("LINEUP_PLATFORM_CONTROLLED failures=",failures)
	get_tree().quit(0 if failures==0 else 1)
