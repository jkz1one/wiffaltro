extends Node
## Controlled actual Shop controls; synthetic funding, no installed save or rendered pixels.
var failures:=0
const SuccessorApp=preload("res://src/presentation/season/successor_dynasty_owner_v1/app.gd")
const SuccessorShop=preload("res://src/presentation/season/successor_dynasty_owner_v1/shop_window.gd")
const PlayerCopy=preload("res://src/presentation/season/successor_dynasty_owner_v1/player_item_copy.gd")
const CatalogContext=preload("res://src/gameplay/season/successor_league_general_v2/catalog_context.gd")
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
class StarterApp extends "res://src/presentation/season/successor_dynasty_owner_v1/app.gd":
	func starter_player()->bool:return true
const SuccessorItems=preload("res://src/gameplay/season/successor_league_general_v2/progression.gd")

func need(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("STARTER_SHOP_STYLE_FAIL ",label)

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
	print("STARTER_SHOP_COMPACT ",phase," dialog=",dialog.size," visible_receipt=",receipt.get_global_rect()," actions=",ok.get_global_rect(),"/",cancel.get_global_rect()," scroll=",window._review_scroll.scroll_vertical)

func exercise() -> void:
	get_tree().root.size=Vector2i(1280,720)
	await _frames()
	need(CatalogContext.signature()=="c419abef1ddb48e6f9333d9519ed89aa4853245ec51a6baf3413fefba039dbfc","unchanged gameplay identity")
	var owner: RefCounted=Store.Owner.create_ordinary(443,"standard")
	if owner==null: need(false,"actual ordinary owner");get_tree().quit(1);return
	for i: int in range(4): need(owner.session.choose_player(owner.session.offers()[0]),"real draft choice")
	var app:=StarterApp.new()
	app.career_owner=owner;app.season=owner.session
	var drafted: SeasonBuild=app.season.build
	var build:=SeasonBuild.new(4,drafted._initial_roster,drafted._pool,drafted._blocked)
	print("STARTER_SHOP_FIXTURE_FORMAT ",build._format," roster=",build.roster().size())
	if not build.commit(_command(build,"reward",{"game":0,"win":true})).get("ok",false) or not build.commit(_command(build,"open")).get("ok",false):
		need(false,"controlled synthetic shop funding: "+build.last_error);app.free();get_tree().quit(1);return
	app.season.build=build
	print("STARTER_SHOP_SYNTHETIC_WALLET ",build.cash())
	# Player copy covers the full current gear/sponsor/supply/ability
	# storefront catalogs, but does not alter exact signed source effects.
	var copy_ids:Dictionary={}
	var ownership:Dictionary=SeasonSponsorCatalog.ownership_catalog()
	for id:String in ownership:
		var kind:String=ownership[id].get("kind","")
		if kind in ["gear","sponsor"]:copy_ids[id]=true
	for id:String in SeasonTacticalCatalog.catalog():copy_ids[id]=true
	for id:String in SeasonAbilities.ITEMS:copy_ids[id]=true
	for id:String in copy_ids:
		need(not SuccessorShop.player_effect_copy(id).is_empty(),"plain effect for "+id)
	need(copy_ids.size()==SuccessorShop.PLAYER_EFFECT_COPY.size(),"every mapped item matches a real catalog identity")
	need(SeasonGearCatalog.item("A02").effect.contains("Smooth entry") and SuccessorShop.player_effect_copy("A02").contains("Power hits are 8% slower"),"raw tuning stays authored while player copy retains tradeoff")
	print("SHOP_COPY_COVERAGE ",copy_ids.size()," catalog identities")
	var window:=SuccessorShop.new();window.app=app
	app.menu=SeasonMenu.new();add_child(app.menu);app.menu.add_child(window)
	window.popup_centered();await _frames()
	window.size=Vector2i(1000,650);await _frames()
	var grid: GridContainer=window.find_child("ShopOffers",true,false)
	need(grid!=null and grid.columns==2 and grid.get_child_count()==build.view().shop.offers.size(),"actual offer panels grouped normal")
	if grid!=null:
		for card: Node in grid.get_children():
			var offer: String=card.get_meta("shop_offer","")
			var row: HBoxContainer=card.find_child("ShopCategory",true,false)
			var id: String=build.view().shop.offers.get(offer,"")
			need(row!=null and row.get_meta("shop_glyph","")==SuccessorShop._shop_glyph_kind(id),"actual typed offer category glyph")
			if row!=null:
				need(row.get_child_count()==2 and row.get_child(0) is TextureRect and row.get_child(0).texture!=null and row.get_child(1) is Label,"original labelled category remains")
	need(window._heading.get_theme_font("font") is FontVariation,"shop sports masthead")
	need(window._balance.text=="%d SEASON CASH"%build.cash() and window.find_child("ShopWallet",true,false)!=null,"sticky real wallet")
	var first:=window._starter_first_action()
	need(window._scroll.scroll_vertical==0 and window.gui_get_focus_owner()==window._scroll,"normal initial Shop opens at top with neutral browse focus")
	need(first!=null and window._scroll.get_node_or_null(window._scroll.focus_next)==first and window._scroll.get_node_or_null(window._scroll.focus_neighbor_bottom)==first,"keyboard/controller path to first action")
	var browse_before:=build.to_data()
	var event:=InputEventAction.new()
	event.action=&"ui_accept";event.pressed=true
	window._starter_browse_input(event)
	await _frames()
	need(window.gui_get_focus_owner()==first and window._pending.is_empty() and build.to_data()==browse_before,"browse Accept only moves focus, no quote or purchase")
	# The actual item overlay and tooltip are browsing only: exact authored
	# product labels and available quote messages, never a shop command.
	var info:Button=grid.get_child(0).find_child("ShopDetails",true,false)
	need(info!=null and info.icon!=null and info.has_meta("shop_details"),"item-specific details icon")
	if info!=null:
		window._scroll.ensure_control_visible(info)
		await _frames()
		info.grab_focus()
		info.mouse_entered.emit()
		await _frames();await _frames()
		print("SHOP_PREVIEW_LAYOUT source=",window._shop_preview_source==info," visible=",window._shop_preview.visible," alpha=",window._shop_preview.modulate.a," popup=",window._shop_preview.get_global_rect()," target=",info.get_global_rect()," scroll=",window._scroll.get_global_rect())
		need(window._shop_preview.visible and window._shop_preview.modulate.a>0.9 and window._shop_preview_source==info and window._shop_preview_icon.texture!=null,"focus and hover reveal product preview")
		need(window._scroll.get_global_rect().encloses(window._shop_preview.get_global_rect()),"preview stays inside offer viewport, not fixed controls")
		need(not window._shop_preview_title.text.contains("\n") and not window._shop_preview_title.text.contains("Smooth entry"),"plain title separated from product effect")
		need(build.to_data()==browse_before and window._pending.is_empty(),"hover never creates a quote or spends")
		info.pressed.emit();await _frames()
		need(window._shop_detail.visible and window._shop_shade.visible and not window._shop_preview.visible and window._shop_detail_icon.texture!=null,"read-only lightbox and backdrop")
		need(not window._shop_detail_title.text.is_empty() and not window._shop_detail_text.text.is_empty() and window._pending.is_empty() and build.to_data()==browse_before,"lightbox uses real offer without quote or purchase")
		need(not window._shop_detail_title.text.contains("\n") and not window._shop_detail_text.text.contains("Smooth entry"),"detail title and plain copy omit developer wording")
		window._shop_detail.hide();await _frames()
		need(not window._shop_shade.visible and window.gui_get_focus_owner()==info and build.to_data()==browse_before,"detail dismiss restores focus without changing wallet")
		window._hide_shop_preview()
	window.size=Vector2i(700,400);await _frames()
	need(grid!=null and grid.columns==1 and grid.get_global_rect().end.x<=window.size.x,"compact offers no overflow")
	if info!=null:
		window._scroll.ensure_control_visible(info);await _frames()
		info.grab_focus();info.mouse_entered.emit();await _frames();await _frames()
		need(window._shop_preview.visible and window._scroll.get_global_rect().encloses(window._shop_preview.get_global_rect()),"compact popup stays above fixed footer")
		need(not window._shop_preview.get_global_rect().intersects(window._back.get_global_rect()) and build.to_data()==browse_before,"compact popup does not cover back or spend")
		window._hide_shop_preview()
	var snapshot:=build.to_data()
	var pack:=_button(window._body,"Open fixed development pack")
	if pack==null: need(false,"actual legal pack quote");window.queue_free();await _frames();app.free();get_tree().quit(1);return
	var quote: Dictionary=pack.get_meta("shop_quote")
	var command: Dictionary=pack.get_meta("shop_command")
	var before:=build.cash()
	pack.pressed.emit();await _frames()
	need(window._confirm.visible and window._shop_shade.visible and not window._shop_detail.visible and window._pending==command and window._review_summary.visible and not window._review_scroll.is_ancestor_of(window._review_summary),"exact pending quote and fixed summary")
	need(window._review_summary.text.contains("%d → %d"%[before,int(quote.after.wallet.cash)]) and window._review_summary.text.contains("COST %d"%build.pack_price()),"exact cash cost and balance")
	await _compact_review(window,"ordinary pack")
	window._confirm.canceled.emit();window._confirm.hide();await _frames()
	need(not window._shop_shade.visible and window._pending.is_empty() and build.to_data()==snapshot,"cancel no purchase and clears lightbox shade")
	window._refresh();await _frames()
	var refreshed:=window._starter_first_action()
	need(refreshed!=null and window._scroll.get_node_or_null(window._scroll.focus_next)==refreshed and window._scroll.get_node_or_null(window._scroll.focus_neighbor_bottom)==refreshed and build.to_data()==snapshot,"refreshed browse path names current offer, no purchase")
	# One controlled detached purchase solely to exercise the actual
	# Equipped inventory projection. Never call an App or Store writer.
	var gear_button:Button=null
	for button:Node in window._body.find_children("*","Button",true,false):
		if button.has_meta("gear_offer") and not button.disabled and button.has_meta("shop_command") and button.get_meta("shop_quote",{}).get("ok",false):
			gear_button=button;break
	need(gear_button!=null,"legal authored gear offer for Equipped projection")
	if gear_button!=null:
		var selected:Dictionary=gear_button.get_meta("shop_command")
		var item_id:String=build.view().shop.offers.get(selected.offer,"")
		need(build.commit(selected).get("ok",false),"controlled detached gear purchase to demonstrate Equipped")
		var ledger_snapshot:=build.to_data()
		var original:Dictionary=SeasonLoadoutData.pages(app)
		var original_snapshot:=original.duplicate(true)
		var plain:Dictionary=PlayerCopy.loadout_pages(original)
		var found:bool=false
		for i:int in range(original.gear.size()):
			var row:Dictionary=plain.gear[i]
			var raw:Dictionary=original.gear[i]
			if row.get("icon_code","")==item_id:
				found=true
				need(not raw.receipt.is_empty() and row.effect==PlayerCopy.player_effect_copy(item_id) and row.effect!=raw.effect,"actual owned item uses same Shop description in Equipped")
				var identity:=row.duplicate(true);identity.effect=raw.effect
				need(identity==raw,"receipt, name, slot, and status remain exact")
				var live_text:Dictionary=original.duplicate(true)
				live_text.gear[i].effect+="\nLive status: two uses"
				var live_plain:Dictionary=PlayerCopy.loadout_pages(live_text)
				need(live_plain.gear[i].effect==row.effect+"\nLive status: two uses","dynamic detail suffix preserved")
		need(found and original==original_snapshot and build.to_data()==ledger_snapshot,"read-only Equipped projection preserves original data and actual ledger")
		print("EQUIPPED_PLAYER_COPY_CONTROLLED item=",item_id," receipt_identity=true live_suffix=true writes=false")
	need(not FileAccess.file_exists(Store.INSTALLED_PATH),"no installed save")
	window.queue_free();await _frames();app.menu.queue_free();await _frames();app.free()
	print("STARTER_SHOP_CONTROLLED failures=",failures," visual_render=false installed_writer=false")
	get_tree().quit(0 if failures==0 else 1)
