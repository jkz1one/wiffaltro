extends Control
signal return_requested
const Rules=preload("res://studio/league_document.gd")
const Roster=preload("res://studio/roster_document.gd")
var document: Dictionary={}
var selected_id: String="standard:0"
var _rows: Dictionary={}
var _saved: String=""
var _history: Array[Dictionary]=[]
var _updating:=false
var _shell: PanelContainer
var _status: Label
var _notice: Label
var _league: OptionButton
var _tier: OptionButton
var _policy: Label
var _win_delta: SpinBox
var _loss_delta: SpinBox
var _own: SpinBox
var _opponent: SpinBox
var _scenario: Label
var _revisions: OptionButton
var _return_dialog: ConfirmationDialog

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);theme=ClubhouseTheme.create()
	_rows=Rules.catalog();document=Rules.new_document();_saved=Rules.encode(document)
	_build();_refresh();_refresh_revisions()

func _label(parent: Node,value: String,font_size: int=18)->Label:
	var label:=Label.new();label.text=value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label);return label

func _button(parent: Node,value: String,action: Callable)->Button:
	var button:=Button.new();button.text=value;button.custom_minimum_size.y=36;button.pressed.connect(action);parent.add_child(button);return button

func _spin(parent: Node,lo: int,hi: int,value: int)->SpinBox:
	var input:=SpinBox.new();input.min_value=lo;input.max_value=hi;input.step=1;input.value=value
	input.custom_minimum_size.x=100;parent.add_child(input);return input

func _build()->void:
	_shell=PanelContainer.new();_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell.add_theme_stylebox_override("panel",ClubhouseTheme.surface(false,12));add_child(_shell)
	var layout:=VBoxContainer.new();_shell.add_child(layout)
	var header:=HBoxContainer.new();layout.add_child(header)
	_label(header,"LEAGUE  /  RULES LAB",26);_button(header,"Return to roster",request_return)
	_status=_label(layout,"",14)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;layout.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(content)
	var choices:=HBoxContainer.new();content.add_child(choices)
	_league=OptionButton.new();_league.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for league: String in Rules.Unlocks.IDS:
		_league.add_item(league.capitalize());_league.set_item_metadata(_league.item_count-1,league)
	_league.item_selected.connect(func(_i: int)->void:_choose());choices.add_child(_league)
	_tier=OptionButton.new()
	for tier: int in range(5):_tier.add_item("Base" if tier==0 else "D%d"%tier)
	_tier.item_selected.connect(func(_i: int)->void:_choose());choices.add_child(_tier)
	_policy=_label(content,"",16)
	_label(content,"PROPOSED BASE GAME CASH DELTAS  /  Draft, not live rewards",16)
	var values:=GridContainer.new();values.columns=2;content.add_child(values)
	_label(values,"Win adjustment",16);_win_delta=_spin(values,-24,100,0)
	_label(values,"Loss adjustment",16);_loss_delta=_spin(values,-24,100,0)
	_win_delta.value_changed.connect(func(_v: float)->void:_edit());_loss_delta.value_changed.connect(func(_v: float)->void:_edit())
	var actions:=HBoxContainer.new();content.add_child(actions)
	_button(actions,"Undo",_undo);_button(actions,"Revert tier",_revert)
	_label(content,"Hypothetical final score (base reward only)",16)
	var scores:=GridContainer.new();scores.columns=2;content.add_child(scores)
	_label(scores,"Club runs",16);_own=_spin(scores,0,9999,7)
	_label(scores,"Opponent runs",16);_opponent=_spin(scores,0,9999,2)
	_own.value_changed.connect(func(_v: float)->void:_compare());_opponent.value_changed.connect(func(_v: float)->void:_compare())
	_scenario=_label(content,"",18)
	var row:=HBoxContainer.new();layout.add_child(row)
	var save:=_button(row,"Save rule proposal",_save);ClubhouseTheme.primary(save)
	_revisions=OptionButton.new();_revisions.fit_to_longest_item=false;_revisions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(_revisions)
	_button(row,"Open",_open_saved);_notice=_label(layout,"",14)
	_return_dialog=ConfirmationDialog.new();_return_dialog.title="Unsaved league proposal"
	_return_dialog.dialog_text="Save proposed rule adjustments before returning?"
	_return_dialog.ok_button_text="Save & return";_return_dialog.cancel_button_text="Cancel"
	_return_dialog.add_button("Discard & return",false,&"discard")
	_return_dialog.confirmed.connect(_save_and_return)
	_return_dialog.custom_action.connect(func(action: StringName)->void:
		if action==&"discard" and _return_dialog.visible:return_requested.emit())
	_return_dialog.about_to_popup.connect(func()->void:_return_dialog.get_cancel_button().grab_focus.call_deferred())
	add_child(_return_dialog)

func _dirty()->bool:
	return not document.is_empty() and Rules.encode(document)!=_saved

func _choose()->void:
	if _updating:return
	selected_id=Rules.key(str(_league.get_item_metadata(_league.selected)),_tier.selected)
	_refresh()

func _refresh()->void:
	_updating=true
	var valid:=Roster.studio_storage_admitted() and not document.is_empty() and _rows.has(selected_id)
	_win_delta.editable=valid;_loss_delta.editable=valid
	if valid:
		var row: Dictionary=_rows[selected_id]
		_policy.text="Entry requirement: "+row.requirement+"\nHeld capacity %d / Sponsors %d / Positive reroll surcharge %d\nSponsor term: %s / Pair sweep bonus: %d\nAuthored policy, not verified earned entry."%[row.capacity.held,row.capacity.sponsors,row.positive_reroll_surcharge,row.sponsor_term if not row.sponsor_term.is_empty() else "base",row.sweep_bonus]
		_win_delta.min_value=-Rules._minimum(row.rules,true);_loss_delta.min_value=-Rules._minimum(row.rules,false)
		var change: Dictionary=document.changes.get(selected_id,{})
		_win_delta.set_value_no_signal(change.get("win_delta",0));_loss_delta.set_value_no_signal(change.get("loss_delta",0))
	_status.text="LEAGUE PROPOSAL / %s / Actual game unchanged"%("UNSAVED" if _dirty() else "SAVED OR BASELINE")
	_updating=false;_compare()

func _compare()->void:
	if _updating or not is_instance_valid(_scenario):return
	var result:=Rules.scenario(document,selected_id,int(_own.value),int(_opponent.value))
	if result.is_empty():_scenario.text="Choose a valid non-tied final score.";return
	_scenario.text="CURRENT BASE: %d Cash  /  PROPOSED: %d Cash\n%s  %s%d adjustment. Excludes sponsor, pair and season rewards; no actual reward is generated."%[result.current,result.proposed,"Win" if result.win else "Loss","+" if result.delta>=0 else "",result.delta]

func _apply(candidate: Dictionary)->void:
	if candidate.is_empty():_refresh();_notice.text="Invalid proposal refused.";return
	if candidate==document:return
	_history.append(document.duplicate(true))
	if _history.size()>100:_history.pop_front()
	document=candidate;_refresh()

func _edit()->void:
	if _updating:return
	_apply(Rules.set_deltas(document,selected_id,_win_delta.value,_loss_delta.value))

func _undo()->void:
	if _history.is_empty():return
	document=_history.pop_back();_refresh()

func _revert()->void:
	_apply(Rules.set_deltas(document,selected_id,0,0))

func _refresh_revisions()->void:
	_revisions.clear();_revisions.add_item("Choose league proposal")
	for id: String in Rules.revisions():
		var saved:=Rules.open_revision(id);_revisions.add_item("%d changed / %s"%[saved.changes.size(),id.substr(0,8)])
		_revisions.set_item_metadata(_revisions.item_count-1,id)

func _save()->void:
	_save_revision()

func _save_revision()->bool:
	var path:=Rules.save_revision(document)
	if path.is_empty():_notice.text="Save refused; draft retained.";return false
	_saved=Rules.encode(document);_refresh_revisions();_refresh()
	_notice.text="Saved league proposal "+path.get_file().get_basename().substr(0,12);return true

func _open_saved()->void:
	if _revisions.selected<=0:return
	var candidate:=Rules.open_revision(str(_revisions.get_item_metadata(_revisions.selected)))
	if candidate.is_empty():_notice.text="Missing or stale proposal.";return
	_apply(candidate);_saved=Rules.encode(document);_refresh()

func request_return()->void:
	if _return_dialog.visible:return
	if _dirty():_return_dialog.popup_centered(Vector2i(470,195))
	else:return_requested.emit()

func _save_and_return()->void:
	if _save_revision():return_requested.emit()
	else:_return_dialog.popup_centered.call_deferred(Vector2i(470,195))
