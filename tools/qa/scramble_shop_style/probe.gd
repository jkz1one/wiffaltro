extends Node
## Controlled actual Shop controls; synthetic funding, no installed save or rendered pixels.
var failures:=0
const SuccessorApp=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const SuccessorShop=preload("res://src/presentation/season/successor_dynasty_owner_v1/shop_window.gd")
const CatalogContext=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
const SuccessorItems=preload("res://src/gameplay/season/successor_league_general_v2/progression.gd")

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

# Headless controls can prove bounds and focus ownership, not native pixels.
func _compact_review(window: SeasonShopWindow,phase: String) -> void:
	var dialog:=window._confirm
	# Godot reports a zero-sized desktop under the headless driver and
	# popup_centered clamps there to its 200 px fallback. Test the actual
	# controls at the requested client size; native popup bounds remain open.
	if DisplayServer.screen_get_size()==Vector2i.ZERO:
		var requested:=Vector2i(window.size.x-32,window.size.y-48)
		dialog.size=requested
		await _frames()
		dialog.size=requested
		await _frames()
	var receipt:=window._review_summary
	var ok:=dialog.get_ok_button()
	var cancel:=dialog.get_cancel_button()
	var bounds:=Rect2(Vector2.ZERO,Vector2(dialog.size))
	need(window.size==Vector2i(700,400) and dialog.size.x<=window.size.x and dialog.size.y<=window.size.y,phase+" compact modal fits shop")
	var fixed: Array[Control]=[receipt,ok,cancel]
	for control: Control in fixed:
		need(control.is_visible_in_tree() and control.size.x>0 and control.size.y>0 and bounds.encloses(control.get_global_rect()),phase+" fixed control inside modal")
	need(not receipt.get_global_rect().intersects(ok.get_global_rect()) and not receipt.get_global_rect().intersects(cancel.get_global_rect()) and not ok.get_global_rect().intersects(cancel.get_global_rect()),phase+" receipt and actions separate")
	need(dialog.gui_get_focus_owner()==cancel,phase+" Cancel owns default focus")
	var before: Array[Rect2]=[receipt.get_global_rect(),ok.get_global_rect(),cancel.get_global_rect()]
	var bar:=window._review_scroll.get_v_scroll_bar()
	window._review_scroll.scroll_vertical=int(maxf(0.0,bar.max_value-bar.page))
	await _frames()
	for i: int in range(fixed.size()):
		need(fixed[i].get_global_rect()==before[i] and fixed[i].is_visible_in_tree(),phase+" fixed controls remain during scroll")
	print("SCRAMBLE_SHOP_COMPACT ",phase," dialog=",dialog.size," visible_receipt=",receipt.get_global_rect()," actions=",ok.get_global_rect(),"/",cancel.get_global_rect()," scroll=",window._review_scroll.scroll_vertical)

# Read-only details are shared with ordinary storefronts, but the
# already-paid reveal and its original action remain the only authority.
func _details_probe(window:Variant,card:Node,build:SeasonBuild,title_fragment:String,body_fragment:String)->void:
	var info:Button=card.find_child("ShopDetails",true,false)
	need(info!=null and info.icon!=null and info.has_meta("shop_details"),"typed Scramble details action")
	if info==null:return
	var snapshot:=build.to_data()
	window._scroll.ensure_control_visible(info);await _frames()
	info.grab_focus();info.mouse_entered.emit();await _frames();await _frames()
	need(window._shop_preview.visible and window._shop_preview.modulate.a>0.9 and window._shop_preview_source==info and Rect2(Vector2.ZERO,Vector2(window.size)).encloses(window._shop_preview.get_global_rect()),"Scramble hover/focus preview stays within compact Shop")
	info.pressed.emit();await _frames();await _frames()
	need(window._shop_detail.visible and window._shop_shade.visible and not window._shop_preview.visible and window._shop_detail_title.text.contains(title_fragment) and window._shop_detail_text.text.contains(body_fragment),"read-only Scramble item dialogue with real title and cost")
	need(window._pending.is_empty() and build.to_data()==snapshot,"Scramble details cannot spend or select a card")
	window._shop_detail.hide();await _frames()
	need(not window._shop_shade.visible and window.gui_get_focus_owner()==info and build.to_data()==snapshot,"Scramble details return restores focus and exact paid state")
	window._hide_shop_preview()

func exercise() -> void:
	var successor: bool=OS.get_environment("WIFFALTRO_SHOP_STYLE_SUCCESSOR")=="1"
	get_tree().root.size=Vector2i(1280,720)
	await _frames()
	print("SCRAMBLE_SHOP_PROBE_VIEWPORT root=",get_tree().root.size," screen=",DisplayServer.screen_get_size())
	var rules:=LeagueRules.capture("scramble",0,443)
	var fingerprint: String=CatalogContext.signature()
	print("SCRAMBLE_SHOP_GAMEPLAY_FINGERPRINT ",fingerprint)
	if fingerprint!="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc":
		need(false,"current verified Career fingerprint unchanged");get_tree().quit(1);return
	var app: SeasonApp=SuccessorApp.new() if successor else SeasonApp.new()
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
	var window: SeasonShopWindow=SuccessorShop.new() if successor else SeasonShopWindow.new()
	window.app=app
	if successor:
		# In-memory generated owner window, no save, real origin/quote guard.
		app.menu=SeasonMenu.new()
		add_child(app.menu)
		app.set("installed_dugout_d1_draft",{"state":"scramble_paid"})
		app.set("_installed_dugout_d1_shop",window)
		app.menu.add_child(window)
	else:
		add_child(window)
	window.popup_centered()
	await _frames()
	window.size=Vector2i(700,400);await _frames()
	var snapshot:=build.to_data()
	var pack_button:=_button(window._body,"Open fixed development pack")
	if pack_button==null:
		need(false,"sealed pack quote visible");window.queue_free();app.free();get_tree().quit(1);return
	var command: Dictionary=pack_button.get_meta("shop_command")
	var quote: Dictionary=pack_button.get_meta("shop_quote")
	var expected_after: int=int(quote.after.wallet.cash)
	need(window._balance.text=="18 SEASON CASH" and pack_button.text.contains("%d Cash"%build.pack_price()),"sticky native wallet and exact pack price")
	need(pack_button.get_parent().get_parent().get_parent().has_meta("scramble_sealed_pack") or window._body.find_children("*","PanelContainer",true,false).any(func(n: Node)->bool:return n.has_meta("scramble_sealed_pack")),"sealed fixed pack grouped")
	if successor:
		var sealed:Node=null
		for panel:Node in window._body.find_children("*","PanelContainer",true,false):
			if panel.has_meta("scramble_sealed_pack"):sealed=panel;break
		need(sealed!=null,"sealed pack panel before detail")
		if sealed!=null:await _details_probe(window,sealed,build,"DEVELOPMENT PACK","%d Cash"%build.pack_price())
	pack_button.pressed.emit();await _frames()
	need(window._confirm.visible and (not successor or window.get("_shop_shade").visible) and window._pending==command and window._review_summary.visible and not window._review_scroll.is_ancestor_of(window._review_summary),"fixed cash quote outside scroll")
	need(window._review_summary.text.contains("18 → %d"%expected_after) and window._review_summary.text.contains("COST %d"%build.pack_price()),"summary exactly matches verified quote")
	need(window._confirm.get_ok_button().visible and window._confirm.get_cancel_button().visible,"review controls visible")
	await _compact_review(window,"sealed")
	window._confirm.canceled.emit();window._confirm.hide();await _frames()
	need(window._pending.is_empty() and build.to_data()==snapshot and (not successor or not window.get("_shop_shade").visible),"cancel preserves exact ledger and clears shade")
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
		var name: String=SuccessorItems.display_item(card_id).name if successor else PitchCatalogPresentation.display_item(card_id).name
		var button:=_button(card,name)
		need(card_id in reveal and button!=null and button.get_meta("shop_quote_group")==card,"exact choice/action group")
	window.size=Vector2i(1000,650);window._layout_pack_grid();await _frames()
	need(window._pack_grid.columns==3,"normal window shows three fixed-choice columns")
	window.size=Vector2i(700,400);window._layout_pack_grid();await _frames()
	if successor:
		for card:Node in window._pack_grid.get_children():
			var id:String=card.get_meta("fixed_pack_card")
			var title:String=SuccessorItems.display_item(id).name
			need(card.find_child("ShopCategory",true,false)!=null,"fixed reveal retains labelled glyph")
			if card.get_index()==0:await _details_probe(window,card,build,title,"0 EXTRA SEASON CASH")
		need(build.to_data()==opened and build.view().shop.cards==reveal,"view details never changes fixed pack")
	var selected: Button=null
	for card: Node in window._pack_grid.get_children():
		for node: Node in card.find_children("*","Button",true,false):
			if node is Button and not node.disabled and not node.has_meta("shop_details"):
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
			need(window._confirm.visible and (not successor or window.get("_shop_shade").visible) and window._review_summary.text.contains("NO EXTRA CASH") and window._review_summary.text.contains("%d → %d"%[expected_after,expected_after]),"paid pack recipient review has zero additional cost")
			await _compact_review(window,"paid recipient")
			window._confirm.canceled.emit();window._confirm.hide();await _frames()
			need(window._pending.is_empty() and build.to_data()==opened,"cancel recipient review is inert")
		var cancel:=_button(window._body,"CANCEL TARGETING")
		if cancel!=null: cancel.pressed.emit();await _frames()
		need(build.to_data()==opened and build.view().shop.cards==reveal,"same fixed reveal after browsing")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed save")
	window.queue_free();await _frames()
	if successor and is_instance_valid(app.menu): app.menu.queue_free();await _frames()
	app.free()
	print("SCRAMBLE_SHOP_STYLE_CONTROLLED successor=",successor," failures=",failures," visual_render=false saves=0")
	get_tree().quit(0 if failures==0 else 1)
