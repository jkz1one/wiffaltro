extends Control
signal return_requested
const Venue=preload("res://studio/venue_document.gd")
const Roster=preload("res://studio/roster_document.gd")
class SiteMap extends Control:
	var document: Dictionary={}
	func _draw()->void:
		var font:=get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO,size),ClubhouseTheme.INK)
		var origin:=Vector2(size.x/2,size.y-34)
		var scale_value:=minf(size.x/32.0,(size.y-55.0)/22.0)
		draw_line(origin,origin+Vector2(-12,-20)*scale_value,ClubhouseTheme.LINE,1)
		draw_line(origin,origin+Vector2(12,-20)*scale_value,ClubhouseTheme.LINE,1)
		draw_circle(origin,5,ClubhouseTheme.PAPER)
		draw_string(font,origin+Vector2(-20,22),"Plate",HORIZONTAL_ALIGNMENT_LEFT,-1,12,ClubhouseTheme.PAPER)
		for site: String in StadiumStarterLayout.SITES:
			var p: Vector3=StadiumStarterLayout.SITES[site]
			var center:=origin+Vector2(p.x,-p.z)*scale_value
			var text_value: String=site
			var tint:=ClubhouseTheme.MUTED
			if document.get("cone_site")==site:text_value+="  Cone";tint=ClubhouseTheme.GOLD
			if document.get("chair_site")==site:text_value+="  Chair";tint=ClubhouseTheme.GOLD
			draw_circle(center,6,tint)
			draw_string(font,center+Vector2(-24,-8),text_value,HORIZONTAL_ALIGNMENT_LEFT,-1,12,tint)
		if document.get("receiver",false):draw_circle(origin+Vector2(0,1.05)*scale_value,5,ClubhouseTheme.GOLD)

var document: Dictionary={}
var roster_draft: Dictionary={}
var player_id: String=""
var _saved: String=""
var _history: Array[Dictionary]=[]
var _updating:=false
var _shell: PanelContainer
var _status: Label
var _notice: Label
var _cleared: CheckButton
var _receiver: CheckButton
var _cone: OptionButton
var _chair: OptionButton
var _yaw: OptionButton
var _map: SiteMap
var _summary: Label
var _revisions: OptionButton
var _return_dialog: ConfirmationDialog
var _lab: PitchBatLab
var _test: Button
var _asset_toggle: Button
var _asset_panel: VBoxContainer
var _asset_search: LineEdit
var _asset_picker: OptionButton
var _asset_quantity: SpinBox
var _asset_trial: CheckButton
var _asset_details: Label
var _asset_rows: Dictionary={}
var _asset_id: String=""

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);theme=ClubhouseTheme.create()
	document=Venue.new_document();_saved=Venue.encode(document)
	_asset_rows=Venue.asset_catalog()
	_build();_refresh();_refresh_revisions()

func _label(parent: Node,value: String,font_size: int=18)->Label:
	var label:=Label.new();label.text=value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label);return label

func _button(parent: Node,value: String,action: Callable)->Button:
	var button:=Button.new();button.text=value;button.custom_minimum_size.y=36;button.pressed.connect(action);parent.add_child(button);return button

func _site_picker(parent: Node)->OptionButton:
	var picker:=OptionButton.new();picker.add_item("Stored");picker.set_item_metadata(0,"")
	var sites: Array=StadiumStarterLayout.SITES.keys();sites.sort()
	for site: String in sites:
		picker.add_item(site);picker.set_item_metadata(picker.item_count-1,site)
	picker.item_selected.connect(func(_i: int)->void:_edit());parent.add_child(picker);return picker

func _build()->void:
	_shell=PanelContainer.new();_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,12));add_child(_shell)
	var layout:=VBoxContainer.new();_shell.add_child(layout)
	var header:=HBoxContainer.new();layout.add_child(header)
	_label(header,"YARD  /  VENUE LAB",26);_button(header,"Return to roster",request_return)
	_status=_label(layout,"",14)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;layout.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(content)
	_label(content,"Starter property only. Design with real authored sites and exact owned copies. No Career purchase or unlocked asset.",15)
	_cleared=CheckButton.new();_cleared.text="Cleared-yard practice (hypothetical 190 Club Credits)";_cleared.toggled.connect(func(_v: bool)->void:_edit());content.add_child(_cleared)
	_receiver=CheckButton.new();_receiver.text="Backstop chair / Receiver";_receiver.toggled.connect(func(_v: bool)->void:_edit());content.add_child(_receiver)
	var grid:=GridContainer.new();grid.columns=2;content.add_child(grid)
	_label(grid,"Cone site",16);_cone=_site_picker(grid)
	_label(grid,"Woven chair site",16);_chair=_site_picker(grid)
	_label(grid,"Chair orientation",16);_yaw=OptionButton.new();grid.add_child(_yaw)
	for angle: int in [0,90,180,270]:_yaw.add_item("%d°"%angle);_yaw.set_item_metadata(_yaw.item_count-1,angle)
	_yaw.item_selected.connect(func(_i: int)->void:_edit())
	_summary=_label(content,"",16)
	_label(content,"AUTHORED SITE DIAGRAM  /  Actual field preview below",14)
	_map=SiteMap.new();_map.custom_minimum_size=Vector2(260,200);content.add_child(_map)
	var actions:=HBoxContainer.new();content.add_child(actions)
	_button(actions,"Undo",_undo);_button(actions,"Reset yard",_reset)
	_test=_button(content,"Test on actual field",_open_field);ClubhouseTheme.primary(_test)
	_asset_toggle=_button(content,"Browse construction register",_toggle_assets)
	_asset_panel=VBoxContainer.new();_asset_panel.hide();content.add_child(_asset_panel)
	_label(_asset_panel,"CONSTRUCTION REGISTER  /  %d authored entries"%_asset_rows.size(),20)
	_label(_asset_panel,"Inspect current costs and requirements. Hypothetical quotes never earn access, spend Credits, or grant physical placement.",14)
	_asset_search=LineEdit.new();_asset_search.placeholder_text="Search name or item ID";_asset_panel.add_child(_asset_search)
	_asset_search.text_changed.connect(func(_txt: String)->void:_refresh_assets())
	_asset_picker=OptionButton.new();_asset_picker.fit_to_longest_item=false;_asset_panel.add_child(_asset_picker)
	_asset_picker.item_selected.connect(func(index: int)->void:
		_asset_id=str(_asset_picker.get_item_metadata(index));_refresh_asset_quote())
	var quote_row:=HBoxContainer.new();_asset_panel.add_child(quote_row)
	_label(quote_row,"Copies / entitlement",15)
	_asset_quantity=SpinBox.new();_asset_quantity.min_value=1;_asset_quantity.max_value=20;_asset_quantity.value=1
	_asset_quantity.value_changed.connect(func(_v: float)->void:_refresh_asset_quote());quote_row.add_child(_asset_quantity)
	_asset_trial=CheckButton.new();_asset_trial.text="Assume authored requirement met (hypothetical)"
	_asset_trial.toggled.connect(func(_v: bool)->void:_refresh_asset_quote());_asset_panel.add_child(_asset_trial)
	_asset_details=_label(_asset_panel,"",15)
	_refresh_assets()
	var revisions:=HBoxContainer.new();layout.add_child(revisions)
	var save:=_button(revisions,"Save yard revision",_save);ClubhouseTheme.primary(save)
	_revisions=OptionButton.new();_revisions.fit_to_longest_item=false;_revisions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;revisions.add_child(_revisions)
	_button(revisions,"Open",_open_saved)
	_notice=_label(layout,"",14)
	_return_dialog=ConfirmationDialog.new();_return_dialog.title="Unsaved yard proposal"
	_return_dialog.dialog_text="Save this layout before returning?"
	_return_dialog.ok_button_text="Save & return";_return_dialog.cancel_button_text="Cancel"
	_return_dialog.add_button("Discard & return",false,&"discard")
	_return_dialog.confirmed.connect(_save_and_return)
	_return_dialog.custom_action.connect(func(action: StringName)->void:
		if action==&"discard" and _return_dialog.visible:return_requested.emit())
	_return_dialog.about_to_popup.connect(func()->void:_return_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_return_dialog)

func _toggle_assets()->void:
	_asset_panel.visible=not _asset_panel.visible
	_asset_toggle.text="Hide construction register" if _asset_panel.visible else "Browse construction register"
	if _asset_panel.visible:_asset_search.grab_focus()

func _refresh_assets()->void:
	var query:=_asset_search.text.strip_edges().to_lower()
	_asset_picker.clear()
	var ids: Array=_asset_rows.keys();ids.sort()
	var selected: int=-1
	for id: String in ids:
		var row: Dictionary=_asset_rows[id]
		if not query.is_empty() and not (id+" "+str(row.name)+" "+str(row.kind)).to_lower().contains(query):continue
		_asset_picker.add_item(id+"  /  "+str(row.name))
		var index:=_asset_picker.item_count-1
		_asset_picker.set_item_metadata(index,id)
		if id==_asset_id:selected=index
	if _asset_picker.item_count==0:
		_asset_id="";_asset_picker.disabled=true
	else:
		_asset_picker.disabled=false;_asset_picker.select(maxi(0,selected))
		_asset_id=str(_asset_picker.get_item_metadata(_asset_picker.selected))
	_refresh_asset_quote()

func _refresh_asset_quote()->void:
	var row: Dictionary=_asset_rows.get(_asset_id,{})
	if row.is_empty():
		_asset_details.text="No matching authored entries."
		return
	var cost_text: String="Earned reward; not purchasable" if row.kind=="reward" else (
		"Style entitlement: %d Credits"%row.blueprint_price if row.kind=="style" else
		"Blueprint: %d  /  Copy: %d Credits"%[row.blueprint_price,row.copy_price])
	var quote:=Venue.asset_quote(_asset_id,int(_asset_quantity.value),_asset_trial.button_pressed)
	var text_value: String="%s\n%s\nAccess: %s\nRegister: %s"%[row.name,cost_text,row.requirement,row.authority]
	if quote.ok:
		text_value+="\nQuote: %d Credits; blueprint %d"%[quote.cost,quote.blueprint_cost]
		if quote.repeat_cost>=0:text_value+="\nSame quantity after first hypothetical order: %d Credits"%quote.repeat_cost
		else:text_value+="\nNo repeat entitlement."
	else:text_value+="\nQuote refused: "+quote.error
	_asset_details.text=text_value+"\nQuote only. No placement or Career entitlement."

func _dirty()->bool:
	return not document.is_empty() and Venue.encode(document)!=_saved

func _select(picker: OptionButton,value: Variant)->void:
	for i: int in range(picker.item_count):
		if picker.get_item_metadata(i)==value:picker.select(i);return

func _refresh()->void:
	_updating=true
	var valid:=Roster.studio_storage_admitted() and not document.is_empty()
	_test.disabled=not valid or player_id.is_empty()
	if valid:
		_cleared.button_pressed=document.cleared;_receiver.button_pressed=document.receiver
		_select(_cone,document.cone_site);_select(_chair,document.chair_site);_select(_yaw,document.chair_yaw)
		_cone.disabled=not document.cleared;_chair.disabled=not document.cleared;_yaw.disabled=document.chair_site.is_empty()
		var used:int=int(not document.cone_site.is_empty())+int(not document.chair_site.is_empty()) if document.cleared else 4
		_summary.text="%d / 4 live units  /  %s"%[used,"Car cleared in practice; no real credits used." if document.cleared else "Fixed car consumes all four live units."]
		_map.document=document.duplicate(true);_map.queue_redraw()
	_status.text="YARD DRAFT / %s / Career unchanged"%("UNSAVED" if _dirty() else "SAVED OR BASELINE")
	_updating=false

func _edit()->void:
	if _updating or document.is_empty():return
	var candidate:=Venue.set_placement(document,_receiver.button_pressed,str(_cone.get_item_metadata(_cone.selected)),str(_chair.get_item_metadata(_chair.selected)),int(_yaw.get_item_metadata(_yaw.selected)),_cleared.button_pressed)
	if candidate.is_empty():_refresh();_notice.text="Layout refused. Clear the car for live props, use distinct authored sites, and store props before returning to the uncleared yard.";return
	_apply(candidate)

func _apply(candidate: Dictionary)->void:
	if candidate.is_empty() or candidate==document:return
	_history.append(document.duplicate(true))
	if _history.size()>100:_history.pop_front()
	document=candidate;_refresh();_notice.text="Exact native layout accepted in the detached design."

func _undo()->void:
	if _history.is_empty():return
	document=_history.pop_back();_refresh()

func _reset()->void:
	_apply(Venue.new_document())

func _refresh_revisions()->void:
	_revisions.clear();_revisions.add_item("Choose yard revision")
	for id: String in Venue.revisions():
		var saved:=Venue.open_revision(id)
		_revisions.add_item(("Cleared practice" if saved.cleared else "Starter")+"/ "+id.substr(0,8))
		_revisions.set_item_metadata(_revisions.item_count-1,id)

func _save()->void:
	_save_revision()

func _save_revision()->bool:
	var path:=Venue.save_revision(document)
	if path.is_empty():_notice.text="Save refused. Draft retained.";return false
	_saved=Venue.encode(document);_refresh_revisions();_refresh();_notice.text="Saved yard revision "+path.get_file().get_basename().substr(0,12);return true

func _open_saved()->void:
	if _revisions.selected<=0:return
	var candidate:=Venue.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():_notice.text="Missing or stale yard draft.";return
	_apply(candidate);_saved=Venue.encode(document);_refresh()

func _open_field()->void:
	if is_instance_valid(_lab) or _test.disabled:return
	var trial:=Venue.field_trial(document,roster_draft,player_id)
	if trial.is_empty():_notice.text="Exact field trial refused.";return
	_shell.hide();_lab=PitchBatLab.new();_lab._configured_match=trial.state;_lab._stadium_ledger=trial.ledger;_lab._player_home=true;_lab._managed_match=true
	_lab.menu_exit_requested.connect(_close_field);_lab.match_return_requested.connect(_close_field);add_child(_lab)
	if _lab._match_state!=trial.state or not _lab.has_meta("stadium_property"):_close_field();_notice.text="Venue mount refused.";return
	var layer:=CanvasLayer.new();layer.layer=20;_lab.add_child(layer)
	var back:=Button.new();back.text="Return to Venue Lab";back.position=Vector2(12,12);back.theme=theme;back.pressed.connect(_close_field);layer.add_child(back)

func _close_field()->void:
	if not is_instance_valid(_lab):return
	remove_child(_lab);_lab.queue_free();_lab=null;_shell.show();_notice.text="Returned from actual field. Yard draft retained."

func request_return()->void:
	if is_instance_valid(_lab):_close_field();return
	if _return_dialog.visible:return
	if _dirty():_return_dialog.popup_centered(Vector2i(470,195))
	else:return_requested.emit()

func _save_and_return()->void:
	if _save_revision():return_requested.emit()
	else:_return_dialog.popup_centered.call_deferred(Vector2i(470,195))
