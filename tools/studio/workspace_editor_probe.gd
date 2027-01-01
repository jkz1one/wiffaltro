extends Node
const Editor=preload("res://studio/roster_editor.tscn")
const Roster=preload("res://studio/roster_document.gd")
const Pitch=preload("res://studio/pitch_document.gd")
const Economy=preload("res://studio/economy_document.gd")
const Workspace=preload("res://studio/workspace_document.gd")
const SourceCandidate=preload("res://studio/source_candidate.gd")
const Venue=preload("res://studio/venue_document.gd")
const League=preload("res://studio/league_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("WORKSPACE_EDITOR_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var editor=Editor.instantiate();add_child(editor);await get_tree().process_frame
	need(editor._shell.get_combined_minimum_size().x<=700,"compact main navigation width")
	editor._search.text="Bailey";editor._search.text_changed.emit("Bailey")
	editor._ratings.contact.value=10
	var roster_before:=Roster.encode(editor.document)
	var player:=Roster.preview_player(editor.document,editor.selected_id)
	var id: String=String(player.starting_pitches[0].id)
	var source:=Pitch.preview_recipe(Pitch.new_document(),id)
	var pitch:=Pitch.set_value(Pitch.new_document(),id,"nominal_velocity_mps",source.nominal_velocity_mps+2)
	var pitch_path:=Pitch.save_revision(pitch)
	var price_path:=Economy.save_revision(Economy.set_price(Economy.new_document(),"BAT-CON-01",11))
	var yard_path:=Venue.save_revision(Venue.set_placement(Venue.new_document(),true,"O-L1","O-R1",90,true))
	var league_path:=League.save_revision(League.set_deltas(League.new_document(),"earnings:3",2,-3))
	need(not pitch_path.is_empty() and not price_path.is_empty() and not yard_path.is_empty() and not league_path.is_empty(),"distinct actual draft revisions")
	editor._open_workspace_editor();await get_tree().process_frame
	var ui: Variant=editor._workspace_editor
	if ui==null:get_tree().quit(1);return
	need(ui._shell.get_combined_minimum_size().x<=700 and ui._shell.get_combined_minimum_size().y<=400,"compact workspace minimum")
	var help:Label=ui.find_child("RosterReviewHelp",true,false)
	need(help!=null and "any number of players" in help.text and "one rating change" in help.text and "game stays unchanged" in help.text.to_lower(),"visible review and playable preview scope")
	var real_before:=FileAccess.get_sha256(SourceCandidate.TARGET)
	var review:=SourceCandidate.compile(ui.document)
	need(review.ok and review.candidate.changes.size()==1 and review.candidate.before_sha256==real_before and review.candidate.after_sha256!=real_before,"actual roster source candidate")
	ui._compile_source_review()
	need("Saved source review" in ui._notice.text,"actual source review control")
	var source_path:=SourceCandidate.save(ui.document)
	need(not source_path.is_empty() and FileAccess.file_exists(source_path) and FileAccess.get_sha256(SourceCandidate.TARGET)==real_before,"immutable output, original source unchanged")
	var review_raw:=FileAccess.get_file_as_string(source_path)
	need(not SourceCandidate.verify_review(review_raw).is_empty(),"review independently recompiles self-contained workspace")
	var altered: Dictionary=JSON.parse_string(review_raw)
	altered.proposed_source+="\n# changed review bytes"
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"tampered candidate code refused")
	altered=JSON.parse_string(review_raw);altered.target="src/foreign.gd"
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"foreign path refused")
	altered=JSON.parse_string(review_raw);altered.workspace_revision="0".repeat(64)
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"foreign workspace identity refused")
	print("STUDIO_SOURCE_REVIEW ",source_path)
	var identity_doc:=Workspace.baseline()
	var details:=Roster.details_for(identity_doc.roster,"player.bailey_quinn")
	details.name='Studio "Review"';details.bats=1;details.throws=1;details.switch_hitter=true
	identity_doc.roster=Roster.set_details(identity_doc.roster,"player.bailey_quinn",details)
	var identity_review:=SourceCandidate.compile(identity_doc)
	need(identity_review.ok and identity_review.candidate.target=="src/content/players/bailey_quinn.tres" and identity_review.candidate.changes.size()==4,"actual direct identity source review")
	var identity_path:=SourceCandidate.save(identity_doc)
	need(not identity_path.is_empty() and not SourceCandidate.verify_review(FileAccess.get_file_as_string(identity_path)).is_empty(),"self-contained identity review recompiles")
	need(FileAccess.get_sha256("res://src/content/players/bailey_quinn.tres")==identity_review.candidate.before_sha256,"original player resource unchanged")
	print("STUDIO_IDENTITY_SOURCE_REVIEW ",identity_path)
	var identity_mixed:=identity_doc.duplicate(true)
	identity_mixed.roster.changes=ui.document.roster.changes.duplicate(true)
	var another:=Roster.details_for(identity_mixed.roster,"player.cal_mercer")
	another.name="Studio Cal Review"
	identity_mixed.roster=Roster.set_details(identity_mixed.roster,"player.cal_mercer",another)
	var combined:=SourceCandidate.compile(identity_mixed)
	need(combined.ok and combined.candidate.schema==SourceCandidate.SCHEMA_V3 and combined.candidate.targets.size()==3 and combined.candidate.changes.size()==6,"mixed identity and ratings compile all three source targets together")
	var combined_path:=SourceCandidate.save(identity_mixed)
	var combined_raw:=FileAccess.get_file_as_string(combined_path)
	need(not combined_path.is_empty() and not SourceCandidate.verify_review(combined_raw).is_empty(),"exact self-contained multi-target review")
	altered=JSON.parse_string(combined_raw);altered.targets.pop_back()
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"partial multi-target review refused")
	altered=JSON.parse_string(combined_raw);altered.targets[0].target="src/foreign.gd"
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"foreign multi-target path refused")
	altered=JSON.parse_string(combined_raw);altered.targets[1].proposed_source+="\n# changed"
	need(SourceCandidate.verify_review(SourceCandidate.encode_review(altered)).is_empty(),"tampered secondary target refused")
	for patch: Dictionary in combined.candidate.targets:
		need(FileAccess.get_sha256("res://"+patch.target)==patch.before_sha256,"original target untouched")
	print("STUDIO_MULTI_SOURCE_REVIEW ",combined_path)


	for domain: String in ["pitch","economy","venue","league"]:
		var picker: OptionButton=ui._pickers[domain]
		need(picker.item_count>=3,"actual saved component picker")
		var caption: String=picker.get_item_text(2)
		need("Release speed" in caption if domain=="pitch" else ("Price" in caption if domain=="economy" else ("Starter yard" in caption if domain=="venue" else "Earnings D3" in caption)),"component picker has meaningful subject "+domain)
		picker.select(2);picker.item_selected.emit(2)
	need(Workspace.diff(ui.document).size()==10 and ui._diff.get_child_count()==10 and ui._dirty(),"combined actual visible diff")
	var encoding:=Workspace.encode(ui.document)
	ui._compile_source_review()
	need("Only roster ratings, names and handedness" in ui._notice.text and SourceCandidate.save(ui.document).is_empty() and Workspace.encode(ui.document)==encoding,"mixed draft refused with plain-language scope and no partial compilation")
	ui._preview.pressed.emit();await get_tree().process_frame;await get_tree().physics_frame
	var field: PitchBatLab=ui._lab
	need(is_instance_valid(field) and not ui._shell.visible,"actual combined detached field")
	if is_instance_valid(field):
		var actual: PlayerDefinition=field._match_state.home_team.current_pitcher().definition
		need(field.has_meta("stadium_property"),"combined actual stadium")
		if field.has_meta("stadium_property"):
			var property: StadiumPropertyGeometry=field.get_meta("stadium_property")
			need(property.objects.has("starter-v1:ST-001") and property.objects.has("starter-v1:ST-003") and property.objects.has("starter-v1:ST-079"),"combined exact mounted props")
		need(actual.contact==10 and actual.starting_pitches[0].nominal_velocity_mps>player.starting_pitches[0].nominal_velocity_mps+1.8,"combined roster and edited pitch in actual live state")
		var advance:=InputEventAction.new();advance.action=&"match_advance";advance.pressed=true
		if field._match_presentation_director.blocks_gameplay():field._unhandled_input(advance)
		await get_tree().process_frame
		var press:=InputEventAction.new();press.action=&"pitch_release";press.pressed=true;field._unhandled_input(press)
		await get_tree().create_timer(0.18).timeout
		var release:=InputEventAction.new();release.action=&"pitch_release";release.pressed=false;field._unhandled_input(release)
		need(field._pitch_actor.running and String(field._pitch_actor.parameters.pitch_id)==id,"actual combined pitch launch")
		ui.request_return();await get_tree().process_frame
		need(ui._lab==null and Workspace.encode(ui.document)==encoding,"return retains workspace")
	ui._save();need(not ui._dirty() and ui._revisions.item_count==2,"save portable workspace")
	var saved_id: String=str(ui._revisions.get_item_metadata(1))
	need("Bailey Quinn" in ui._revisions.get_item_text(1) and "Contact" in ui._revisions.get_item_text(1) and "+9" in ui._revisions.get_item_text(1),"saved mixed workspace shows first real change and remainder")
	ui._pickers.pitch.select(1);ui._pickers.pitch.item_selected.emit(1)
	need(Workspace.diff(ui.document).size()==9 and ui._dirty(),"component selection removes only selected draft")
	ui._import_path(ProjectSettings.globalize_path(Workspace.ROOT+"/"+saved_id+".json"))
	need(Workspace.encode(ui.document)==encoding,"validated portable import exact")
	ui._revisions.select(1);ui._open_saved();need(not ui._dirty(),"open saved exact workspace")
	# Two same-count, same-player drafts with different actual values:
	# display identifies the change without relying on a memorized hash.
	var revision_ids: Array[String]=[]
	var revision_encodings: Array[String]=[]
	var component_ids: Array[String]=[]
	var captions: Array[String]=[]
	for value: int in [8,9]:
		var proposal:=Workspace.baseline()
		var stats: Dictionary=Roster.catalog()["player.bailey_quinn"].stats.duplicate()
		stats.contact=value
		proposal.roster=Roster.set_stats(proposal.roster,"player.bailey_quinn",stats)
		var exact:=Workspace.encode(proposal)
		var component_path:=Roster.save_revision(proposal.roster)
		need(not component_path.is_empty(),"independent saved roster")
		component_ids.append(component_path.get_file().get_basename())
		need(Workspace.diff(proposal).size()==1,"one rating in distinct draft")
		ui._apply(proposal);ui._save()
		need(not ui._dirty(),"save distinct draft through actual workspace control")
		revision_ids.append(exact.sha256_text());revision_encodings.append(exact)
		var found: int=-1
		for i: int in range(1,ui._revisions.item_count):
			if str(ui._revisions.get_item_metadata(i))==revision_ids.back():found=i;break
		need(found>0,"full revision ID retained")
		if found>0:
			var caption: String=ui._revisions.get_item_text(found)
			captions.append(caption)
			need("Bailey Quinn" in caption and "Contact" in caption and "→"+str(value) in caption and "+" not in caption,"same-count draft has exact human value")
	need(captions.size()==2 and captions[0].get_slice(" / ",0)!=captions[1].get_slice(" / ",0),"different content labels distinguish equal counts")
	for j: int in revision_ids.size():
		for i: int in range(1,ui._revisions.item_count):
			if str(ui._revisions.get_item_metadata(i))==revision_ids[j]:
				ui._revisions.select(i);ui._open_saved();break
		need(Workspace.encode(ui.document)==revision_encodings[j] and not ui._dirty(),"open exact selected full ID")
	ui._refresh_selectors()
	for j: int in component_ids.size():
		var picker: OptionButton=ui._pickers.roster
		var found: int=-1
		for i: int in range(3,picker.item_count):
			if str(picker.get_item_metadata(i))==component_ids[j]:found=i;break
		need(found>0,"full roster component ID preserved")
		if found>0:
			need("Contact" in picker.get_item_text(found) and "→"+str(8+j) in picker.get_item_text(found),"roster component description distinguishes values")
			picker.select(found);picker.item_selected.emit(found)
			need(Roster.encode(ui.document.roster).sha256_text()==component_ids[j],"actual component choice reopens exact independently saved file")
	for i: int in range(1,ui._revisions.item_count):
		if str(ui._revisions.get_item_metadata(i))==saved_id:
			ui._revisions.select(i);ui._open_saved();break
	need(Workspace.encode(ui.document)==encoding and not ui._dirty(),"original mixed revision still reopens")
	if failures==0:print("WORKSPACE_REVISION_LABELS_PASS equal_count_workspaces=2 equal_count_rosters=2 mixed_reopen=true full_ids=true")
	ui.request_return();await get_tree().process_frame
	need(editor._workspace_editor==null and Roster.encode(editor.document)==roster_before,"return retains original roster draft")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
	print("WORKSPACE_EDITOR_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
