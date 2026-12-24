extends Node
## Controlled actual Shop controls; synthetic funding, no installed save or rendered pixels.
var failures:=0

func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("SCRAMBLE_SHOP_STYLE_FAIL ",label)

func _ready() -> void:
	call_deferred("exercise")

func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

func _command(build: SeasonBuild,op: String,extra: Dictionary={}) -> Dictionary:
	var result: Dictionary={"id":"style-probe:%d"%build.revision(),"rev":build.revision(),"op":op}
	result.merge(extra)
	return result

func _button(root: Node,prefix: String) -> Button:
	for node: Node in root.find_children("*","Button",true,false):
		if node is Button and node.text.begins_with(prefix) and not node.disabled: return node
	return null

func exercise() -> void:
	var rules:=LeagueRules.capture("scramble",0,443)
	var app:=SeasonApp.new()
	app.season=SeasonState.create_closed_league(443,rules,true)
	if app.season==null:
		need(false,"real closed Scramble draft");app.free();get_tree().quit(1);return
	for i: int in range(4): need(app.season.choose_player(app.season.offers()[0]),"real draft choice")
	var drafted: SeasonBuild=app.season.build
	var build:=SeasonBuild.new(4,drafted._initial_roster,drafted._pool,drafted._blocked)
	need(build.enable_league_rules(rules),"matching authored training policy")
	need(build.commit(_command(build,"reward",{"game":0,"win":true})).get("ok",false),"controlled actual earned-game reward")
	need(build.commit(_command(build,"open")).get("ok",false),"controlled actual shop opening")
	app.season.build=build
	var window:=SeasonShopWindow.new();window.app=app;add_child(window);window.popup_centered()
	await _frames()
	var snapshot:=build.to_data()
	var pack_button:=_button(window._body,"Open fixed development pack")
	if pack_button==null:
		need(false,"sealed pack quote visible");window.queue_free();app.free();get_tree().quit(1);return
	var command: Dictionary=pack_button.get_meta("shop_command")
	var quote: Dictionary=pack_button.get_meta("shop_quote")
	var expected_after: int=int(quote.after.wallet.cash)
	need(window._balance.text=="18 SEASON CASH" and pack_button.text.contains("%d Cash"%build.pack_price()),"sticky native wallet and exact pack price")
	need(pack_button.get_parent().get_parent().get_parent().has_meta("scramble_sealed_pack") or window._body.find_children("*","PanelContainer",true,false).any(func(n: Node)->bool:return n.has_meta("scramble_sealed_pack")),"sealed fixed pack grouped")
	pack_button.pressed.emit();await _frames()
	need(window._confirm.visible and window._pending==command and window._review_summary.visible and not window._review_scroll.is_ancestor_of(window._review_summary),"fixed cash quote outside scroll")
	need(window._review_summary.text.contains("18 → %d"%expected_after) and window._review_summary.text.contains("COST %d"%build.pack_price()),"summary exactly matches verified quote")
	need(window._confirm.get_ok_button().visible and window._confirm.get_cancel_button().visible,"review controls visible")
	window._confirm.canceled.emit();window._confirm.hide();await _frames()
	need(window._pending.is_empty() and build.to_data()==snapshot,"cancel preserves exact ledger")
	# A real model commit in this disposable, synthetic build is used only to
	# display its paid fixed reveal. No app/Store writer is called.
	need(build.commit(command).get("ok",false) and build.cash()==expected_after,"controlled fixed reveal paid once")
	var reveal: Array=build.view().shop.cards.duplicate(true)
	var opened:=build.to_data()
	window._refresh();await _frames()
	need(is_instance_valid(window._pack_grid) and window._pack_grid.get_child_count()==reveal.size(),"each fixed card has its own panel")
	window.size=Vector2i(700,400);window._layout_pack_grid();await _frames()
	need(window._pack_grid.columns==1,"compact pack is one chronological column")
	for card: Node in window._pack_grid.get_children():
		need(card is PanelContainer and card.has_meta("fixed_pack_card"),"fixed choice belongs to panel")
		var card_id: String=card.get_meta("fixed_pack_card")
		var name: String=PitchCatalogPresentation.display_item(card_id).name
		var button:=_button(card,name)
		need(card_id in reveal and button!=null and button.get_meta("shop_quote_group")==card,"exact choice/action group")
	window.size=Vector2i(1000,650);window._layout_pack_grid();await _frames()
	need(window._pack_grid.columns==3,"normal window shows three fixed-choice columns")
	var selected: Button=null
	for card: Node in window._pack_grid.get_children():
		for node: Node in card.find_children("*","Button",true,false):
			if node is Button and not node.disabled:
				selected=node;break
		if selected!=null: break
	if selected==null:
		need(false,"at least one revealed legal choice")
	else:
		selected.pressed.emit();await _frames()
		need(build.to_data()==opened,"recipient inspection does not spend or reroll")
		var target: Button=null
		for node: Node in window._body.find_children("*","Button",true,false):
			if node is Button and not node.disabled and node.has_meta("target"):
				target=node;break
		if target==null: need(false,"actual recipient control")
		else:
			target.pressed.emit();await _frames()
			need(window._confirm.visible and window._review_summary.text.contains("NO EXTRA CASH") and window._review_summary.text.contains("%d → %d"%[expected_after,expected_after]),"paid pack recipient review has zero additional cost")
			window._confirm.canceled.emit();window._confirm.hide();await _frames()
			need(window._pending.is_empty() and build.to_data()==opened,"cancel recipient review is inert")
		var cancel:=_button(window._body,"CANCEL TARGETING")
		if cancel!=null: cancel.pressed.emit();await _frames()
		need(build.to_data()==opened and build.view().shop.cards==reveal,"same fixed reveal after browsing")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	window.queue_free();await _frames();app.free()
	print("SCRAMBLE_SHOP_STYLE_CONTROLLED failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)
