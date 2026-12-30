extends Control
signal return_requested
const Economy=preload("res://studio/economy_document.gd")
const Roster=preload("res://studio/roster_document.gd")
var document: Dictionary={}
var selected_id: String=""
var _rows: Dictionary={}
var _saved: String=""
var _history: Array[Dictionary]=[]
var _updating:=false
var _shell: PanelContainer
var _status: Label
var _notice: Label
var _search: LineEdit
var _category: OptionButton
var _items: ItemList
var _name: Label
var _effect: Label
var _price: SpinBox
var _wins: SpinBox
var _losses: SpinBox
var _trial_output: Label
var _trial: Button
var _undo: Button
var _revisions: OptionButton
var _return_dialog: ConfirmationDialog

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=ClubhouseTheme.create()
	_rows=Economy.catalog();document=Economy.new_document();_saved=Economy.encode(document)
	_build();_refresh_items();_refresh_revisions()
	if document.is_empty() or not Roster.studio_storage_admitted():_notice.text="Authoring unavailable outside Studio."

func _label(parent: Node,value: String,size_value: int=18)->Label:
	var label:=Label.new();label.text=value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size_value);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label);return label

func _button(parent: Node,value: String,action: Callable)->Button:
	var button:=Button.new();button.text=value;button.custom_minimum_size.y=36;button.pressed.connect(action);parent.add_child(button);return button

func _spin(parent: Node,maximum: int,initial: int)->SpinBox:
	var input:=SpinBox.new();input.min_value=0;input.max_value=maximum;input.step=1;input.value=initial
	input.custom_minimum_size.x=90;parent.add_child(input);return input

func _build()->void:
	_shell=PanelContainer.new();_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,12));add_child(_shell)
	var layout:=VBoxContainer.new();_shell.add_child(layout)
	var header:=HBoxContainer.new();layout.add_child(header)
	_label(header,"ECONOMY  /  PRICE LAB",24);_button(header,"Return to roster",request_return)
	_status=_label(layout,"",14)
	var body:=HSplitContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;layout.add_child(body)
	var list:=VBoxContainer.new();list.custom_minimum_size.x=184;body.add_child(list)
	_category=OptionButton.new();_category.add_item("All items");_category.add_item("Gear");_category.add_item("Sponsors")
	_category.item_selected.connect(func(_index: int)->void:_refresh_items());list.add_child(_category)
	_search=LineEdit.new();_search.placeholder_text="Search items";_search.text_changed.connect(func(_value: String)->void:_refresh_items());list.add_child(_search)
	_items=ItemList.new();_items.size_flags_vertical=Control.SIZE_EXPAND_FILL;_items.item_selected.connect(_choose);list.add_child(_items)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(content)
	_name=_label(content,"",24)
	_effect=_label(content,"",16)
	var price_row:=HBoxContainer.new();content.add_child(price_row);_label(price_row,"Proposed price (Cash)",16)
	_price=_spin(price_row,Economy.MAX_PRICE,0);_price.value_changed.connect(_edit)
	var actions:=HBoxContainer.new();content.add_child(actions)
	_undo=_button(actions,"Undo",_undo_edit);_button(actions,"Revert item",_revert)
	_label(content,"HYPOTHETICAL BASE PURCHASE  /  Empty loadout, not earned access",16)
	var budget:=GridContainer.new();budget.columns=2;content.add_child(budget)
	_label(budget,"Wins",16);_wins=_spin(budget,10,1);_wins.value_changed.connect(func(_value: float)->void:_clear_trial())
	_label(budget,"Losses",16);_losses=_spin(budget,10,0);_losses.value_changed.connect(func(_value: float)->void:_clear_trial())
	_trial=_button(content,"Compare purchase and resale",_compare);ClubhouseTheme.primary(_trial)
	_trial_output=_label(content,"Run the isolated ledger to compare authored vs proposed price.",16)
	var revisions:=HBoxContainer.new();layout.add_child(revisions)
	var save:=_button(revisions,"Save revision",_save);ClubhouseTheme.primary(save)
	_revisions=OptionButton.new();_revisions.fit_to_longest_item=false;_revisions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;revisions.add_child(_revisions)
	_button(revisions,"Open revision",_open_saved)
	_notice=_label(layout,"",14)
	_return_dialog=ConfirmationDialog.new();_return_dialog.title="Unsaved price draft"
	_return_dialog.dialog_text="Save your proposed prices before returning?"
	_return_dialog.ok_button_text="Save & return";_return_dialog.cancel_button_text="Cancel"
	_return_dialog.add_button("Discard & return",false,&"discard")
	_return_dialog.confirmed.connect(_save_and_return)
	_return_dialog.custom_action.connect(func(action: StringName)->void:
		if action==&"discard" and _return_dialog.visible:return_requested.emit())
	_return_dialog.about_to_popup.connect(func()->void:_return_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_return_dialog)

func _dirty()->bool:
	return not document.is_empty() and Economy.encode(document)!=_saved

func _refresh_items()->void:
	var previous_id:=selected_id
	_updating=true;_items.clear()
	var ids: Array=_rows.keys();ids.sort()
	var query:=_search.text.strip_edges().to_lower()
	var index: int=-1
	for id: String in ids:
		var row: Dictionary=_rows[id]
		if _category.selected==1 and row.kind!="gear" or _category.selected==2 and row.kind!="sponsor":continue
		if not query.is_empty() and not (query in row.name.to_lower() or query in id.to_lower()):continue
		_items.add_item(row.name+(" *" if document.get("changes",{}).has(id) else ""))
		_items.set_item_metadata(_items.item_count-1,id)
		if id==selected_id:index=_items.item_count-1
	if index<0 and _items.item_count>0:index=0
	if index>=0:_items.select(index);selected_id=str(_items.get_item_metadata(index))
	else:selected_id=""
	_refresh_fields();_updating=false
	if selected_id!=previous_id:_clear_trial()

func _choose(index: int)->void:
	if _updating:return
	selected_id=str(_items.get_item_metadata(index));_refresh_fields();_clear_trial()

func _refresh_fields()->void:
	var previous:=_updating;_updating=true
	var valid:=Roster.studio_storage_admitted() and not document.is_empty() and _rows.has(selected_id)
	_price.editable=valid;_trial.disabled=not valid;_undo.disabled=_history.is_empty()
	if valid:
		var row: Dictionary=_rows[selected_id]
		_name.text=row.name+"  /  "+selected_id
		_effect.text="%s  %s %s\n%s\nAuthored price: %d   •   %s"%[row.kind.capitalize(),row.slot.capitalize(),row.rarity,row.effect,row.price,row.status]
		_price.set_value_no_signal(document.changes.get(selected_id,row.price))
	else:_name.text="No matching item";_effect.text=""
	_status.text="PRICE DRAFT / %s / Career unchanged"%("UNSAVED" if _dirty() else "SAVED OR BASELINE")
	_status.add_theme_color_override("font_color",ClubhouseTheme.GOLD if _dirty() else ClubhouseTheme.PAPER)
	_updating=previous

func _clear_trial()->void:
	_trial_output.text="Selection or draft changed. Compare to refresh actual ledger quotes."

func _apply(candidate: Dictionary)->void:
	if candidate.is_empty() or candidate==document:return
	_history.append(document.duplicate(true))
	if _history.size()>100:_history.pop_front()
	document=candidate;_refresh_items();_clear_trial()

func _edit(value: float)->void:
	if not _updating and not selected_id.is_empty():_apply(Economy.set_price(document,selected_id,value))

func _undo_edit()->void:
	if _history.is_empty():return
	document=_history.pop_back();_refresh_items();_clear_trial()

func _revert()->void:
	var candidate:=document.duplicate(true)
	if candidate.is_empty():return
	candidate.changes.erase(selected_id);_apply(Economy.validate(candidate))

func _format_trial(prefix: String,row: Dictionary)->String:
	if row.is_empty():return prefix+" / Trial unavailable"
	if not row.affordable:return "%s / Price %d • Balance %d • Refused: %s"%[prefix,row.price,row.before,row.error]
	return "%s / Price %d • Cash %d → %d • Receipt %d • Resale %s"%[prefix,row.price,row.before,row.after,row.receipt_paid,str(row.resale) if row.resale!=null else "unavailable"]

func _compare()->void:
	var wins:=int(_wins.value);var losses:=int(_losses.value)
	if wins+losses>10:_trial_output.text="Choose no more than ten hypothetical games.";return
	var original:=Economy.purchase_trial(Economy.new_document(),selected_id,wins,losses)
	var draft:=Economy.purchase_trial(document,selected_id,wins,losses)
	_trial_output.text=_format_trial("AUTHORED",original)+"\n\n"+_format_trial("DRAFT",draft)+"\n\nTrial only. Actual offer eligibility, sponsors' game effects and Career rewards are not altered."

func _refresh_revisions()->void:
	_revisions.clear();_revisions.add_item("Choose price revision")
	for id: String in Economy.revisions():
		var saved:=Economy.open_revision(id)
		_revisions.add_item("%d edited / %s"%[saved.changes.size(),id.substr(0,8)])
		_revisions.set_item_metadata(_revisions.item_count-1,id)

func _save()->void:
	_save_revision()

func _save_revision()->bool:
	var path:=Economy.save_revision(document)
	if path.is_empty():_notice.text="Save refused. Draft retained.";return false
	_saved=Economy.encode(document);_refresh_revisions();_refresh_fields();_notice.text="Saved immutable price revision "+path.get_file().get_basename().substr(0,12);return true

func _open_saved()->void:
	if _revisions.selected<=0:return
	var candidate:=Economy.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():_notice.text="Revision missing, stale or invalid.";return
	_apply(candidate);_saved=Economy.encode(document);_refresh_fields();_notice.text="Opened saved prices. Undo restores previous draft."

func request_return()->void:
	if _return_dialog.visible:return
	if _dirty():_return_dialog.popup_centered(Vector2i(470,195))
	else:return_requested.emit()

func _save_and_return()->void:
	if _save_revision():return_requested.emit()
	else:_return_dialog.popup_centered.call_deferred(Vector2i(470,195))
