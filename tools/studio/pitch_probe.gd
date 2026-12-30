extends Node
const Tuning=preload("res://studio/pitch_document.gd")
const Provider=preload("res://src/gameplay/pitching/working_pitch_catalog_v7.gd")
var failures:=0
func need(ok: bool,message: String)->void:
	if not ok:failures+=1;printerr("STUDIO_PITCH_FAIL ",message)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var reopened:=OS.get_environment("WIFFALTRO_STUDIO_PITCH_REOPEN")
	if not reopened.is_empty():
		var document:=Tuning.open_revision(reopened)
		need(not document.is_empty() and Tuning.encode(document).sha256_text()==reopened,"cold exact immutable pitch revision")
		if not document.is_empty():
			var id: String=document.changes.keys()[0]
			need(not Tuning.flight(document,id).is_empty(),"cold reopened pitch actual solver")
		need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no career save")
		print("STUDIO_PITCH_COLD failures=",failures)
		get_tree().quit(0 if failures==0 else 1);return
	var rows:=Tuning.catalog()
	need(rows.size()==34,"actual active conventional catalog")
	var draft:=Tuning.new_document()
	if draft.is_empty():get_tree().quit(1);return
	var id: String=rows.keys()[0]
	var base:=Tuning.preview_recipe(draft,id)
	if base==null:get_tree().quit(1);return
	var speed: float=base.nominal_velocity_mps
	var signature: String=Provider.signature()
	var before:=Tuning.flight(draft,id)
	var changed:=Tuning.set_value(draft,id,"nominal_velocity_mps",speed+2.0)
	var after:=Tuning.flight(changed,id)
	need(not before.is_empty() and not after.is_empty(),"actual aimed flight crosses plate")
	if not before.is_empty() and not after.is_empty():
		need(after.launch_mps>before.launch_mps+1.9 and after.seconds<before.seconds,"changed velocity affects actual solver")
		need(before.points!=after.points,"distinct exact simulation trace")
	need(Tuning.preview_recipe(changed,id).nominal_velocity_mps==speed+2 and Provider.get_recipe(id).nominal_velocity_mps==speed and Provider.signature()==signature,"detached edited recipe and base identity")
	need(Tuning.set_value(draft,id,"nominal_velocity_mps",-1).is_empty(),"reject invalid velocity")
	need(Tuning.set_value(draft,id,"nominal_velocity_mps",NAN).is_empty(),"reject nonfinite")
	need(Tuning.set_value(draft,id,"exotic_shape","fiction").is_empty(),"reject unsupported source field")
	need(Tuning.set_value(draft,"pitch.fake","nominal_velocity_mps",22).is_empty(),"reject unknown recipe")
	var path:=Tuning.save_revision(changed)
	need(not path.is_empty(),"isolated content-addressed revision")
	if not path.is_empty():
		var revision:=path.get_file().get_basename()
		need(Tuning.encode(Tuning.open_revision(revision))==Tuning.encode(changed),"exact decoded revision")
		print("STUDIO_PITCH_REVISION ",revision)
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no career save")
	print("STUDIO_PITCH_CONTROLLED failures=",failures," visual_render=false")
	get_tree().quit(0 if failures==0 else 1)
