extends RefCounted
## Draft-only tuning against authored Forward V7. The actual flight solver
## is shared; recipes and live Career identity never change here.
const Provider=preload("res://src/gameplay/pitching/working_pitch_catalog_v7.gd")
const Roster=preload("res://studio/roster_document.gd")
const Style=preload("res://src/gameplay/pitching/successor_v7/pitch_style_materializer.gd")
const SCHEMA="wiffaltro-studio-pitch-v1"
const ROOT="user://studio_pitch_drafts"
const MAX_BYTES=65536
# Conservative editor ranges within the native authored resource field ranges.
# No arm-slot, shape, acquisition, rarity or identity changes in this slice.
const FIELDS={
	"nominal_velocity_mps":[10.0,60.0], "nominal_spin_rpm":[0.0,6000.0],
	"perforation_influence":[0.0,3.0], "instability_strength":[0.0,12.0],
	"instability_frequency_hz":[0.1,20.0], "control_difficulty":[0.0,2.0],
	"execution_difficulty":[0.0,2.0], "stamina_cost":[0.0,100.0]
}
static var _catalog: Dictionary={}
static var _base: String=""

static func catalog() -> Dictionary:
	if not _catalog.is_empty(): return _catalog.duplicate(true)
	var rows: Dictionary={}
	for recipe: PitchDefinition in Provider.conventional_recipes():
		if recipe==null or recipe.delivery_profile==null or rows.has(String(recipe.id)):return {}
		var row: Dictionary={"name":recipe.display_name,"delivery":String(recipe.delivery_profile.id),"values":{}}
		for field: String in FIELDS:
			var v: float=recipe.get(field)
			if not is_finite(v) or v<FIELDS[field][0] or v>FIELDS[field][1]:return {}
			row.values[field]=v
		rows[String(recipe.id)]=row
	_catalog=rows.duplicate(true)
	return rows

static func base_id() -> String:
	if not _base.is_empty():return _base
	var rows:=catalog()
	var source: String=Provider.signature()
	if rows.is_empty() or source.is_empty():return ""
	_base=(SCHEMA+"\n"+source+"\n"+JSON.stringify(rows,"",true)).sha256_text()
	return _base

static func new_document() -> Dictionary:
	var id:=base_id()
	return {} if id.is_empty() else {"schema":SCHEMA,"base_id":id,"changes":{}}

static func validate(value: Variant) -> Dictionary:
	var rows:=catalog()
	var expected:=base_id()
	if expected.is_empty() or not value is Dictionary or value.size()!=3 or value.get("schema")!=SCHEMA or value.get("base_id")!=expected or not value.get("changes") is Dictionary:return {}
	var changes: Dictionary={}
	for id in value.changes:
		var fields=value.changes[id]
		if not id is String or not rows.has(id) or not fields is Dictionary:return {}
		var row: Dictionary={}
		for field in fields:
			var v=fields[field]
			if not field is String or not FIELDS.has(field) or typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)) or float(v)<FIELDS[field][0] or float(v)>FIELDS[field][1]:return {}
			var number: float=float(v)
			if number!=rows[id].values[field]:row[field]=number
		if not row.is_empty():changes[id]=row
	return {"schema":SCHEMA,"base_id":expected,"changes":changes}

static func set_value(document: Variant,id: String,field: String,value: Variant) -> Dictionary:
	var candidate:=validate(document)
	if candidate.is_empty() or not catalog().has(id) or not FIELDS.has(field):return {}
	var row: Dictionary=candidate.changes.get(id,{}).duplicate()
	row[field]=value
	candidate.changes[id]=row
	return validate(candidate)

static func preview_recipe(document: Variant,id: String) -> PitchDefinition:
	var candidate:=validate(document)
	if candidate.is_empty() or not catalog().has(id):return null
	var source: PitchDefinition=Provider.get_recipe(id)
	if source==null or source.delivery_profile==null:return null
	var recipe: PitchDefinition=source.duplicate(true) as PitchDefinition
	for field: String in candidate.changes.get(id,{}):
		recipe.set(field,candidate.changes[id][field])
	return recipe

# Reuse the exact live materializer rather than recreating its mastery/style
# formulas. Of the eight fields, only pace is scaled by those authorities
# today. Fail closed if a future materializer alters another edited field.
static func materialized_recipe(document: Variant,id: String,level: int,style: int)->PitchDefinition:
	var edited:=preview_recipe(document,id)
	if edited==null:return null
	var base: PitchDefinition=Provider.get_recipe(id)
	var result: PitchDefinition=Style.materialize(id,level,style)
	if base==null or result==null or base.nominal_velocity_mps<=0:return null
	for field: String in FIELDS:
		var authored: float=base.get(field)
		var draft: float=edited.get(field)
		if authored==draft:continue
		if field=="nominal_velocity_mps":
			result.nominal_velocity_mps=draft*(result.nominal_velocity_mps/authored)
		elif float(result.get(field))==authored:
			result.set(field,draft)
		else:return null
	return result

static func preview_exhibition(pitch_draft: Variant,roster_draft: Variant,player_id: String,pitch_id: String,level: int,left_handed: bool)->MatchState:
	var match_state:=Roster.exhibition(roster_draft,player_id)
	if match_state==null:return null
	var player: PlayerDefinition=match_state.home_team.current_pitcher().definition
	var recipe:=materialized_recipe(pitch_draft,pitch_id,level,int(player.pitching_style))
	if recipe==null:return null
	# A deliberate single-pitch practice setup. The source roster and selected
	# player's authored repertoire/hand/mastery are not modified.
	player.starting_pitches=[recipe]
	player.signature_pitch_index=0
	player.throws=PlayerDefinition.Handedness.LEFT if left_handed else PlayerDefinition.Handedness.RIGHT
	return match_state

static func flight(document: Variant,id: String,left_handed: bool=false,seed_value: int=41) -> Dictionary:
	return _flight(preview_recipe(document,id),left_handed,seed_value)

static func styled_flight(document: Variant,id: String,level: int,style: int,left_handed: bool=false,seed_value: int=41)->Dictionary:
	return _flight(materialized_recipe(document,id,level,style),left_handed,seed_value)

static func _flight(recipe: PitchDefinition,left_handed: bool,seed_value: int)->Dictionary:
	if recipe==null:return {}
	var ball: BallSetupDefinition=ContentDB.get_ball_setup(&"ball_setup.fresh")
	var target:=Vector3(0,1.05,0)
	var launch: PitchLaunchParameters=PitchAimSolver.solve(recipe,ball,PitchBatLab.MOUND_ORIGIN,target,left_handed,seed_value)
	if launch==null:return {}
	var crossing: PitchCrossingResult=PitchTrajectorySimulator.simulate_to_plane(launch,0.0)
	if not crossing.crossed or not crossing.point.is_finite() or not crossing.velocity.is_finite() or not is_finite(crossing.elapsed_seconds):return {}
	var state:=PitchState.new()
	state.position=launch.position;state.velocity=launch.velocity
	state.orientation=launch.orientation;state.angular_velocity=launch.angular_velocity
	state.seed=launch.seed;state.pitch_id=launch.pitch_id
	var points: Array[Vector3]=[state.position]
	for tick: int in range(720):
		PitchFlightSolver.step(state,launch)
		if not state.position.is_finite() or not state.velocity.is_finite():return {}
		points.append(state.position)
		if state.position.z<=0:break
	if points.back().z>0:return {}
	return {"points":points,"arrival":crossing.point,"seconds":crossing.elapsed_seconds,
		"speed_mps":crossing.velocity.length(),"launch_mps":launch.velocity.length()}

static func encode(document: Variant) -> String:
	var candidate:=validate(document)
	return "" if candidate.is_empty() else JSON.stringify(candidate,"",true)+"\n"

static func save_revision(document: Variant) -> String:
	if not Roster.studio_storage_admitted():return ""
	var encoded:=encode(document)
	if encoded.is_empty() or encoded.to_utf8_buffer().size()>MAX_BYTES:return ""
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))!=OK:return ""
	var path:=ROOT+"/"+encoded.sha256_text()+".json"
	if FileAccess.file_exists(path):return path if FileAccess.get_file_as_string(path)==encoded else ""
	var pending:=path+".pending"
	if FileAccess.file_exists(pending):return ""
	var file:=FileAccess.open(pending,FileAccess.WRITE)
	if file==null:return ""
	file.store_string(encoded);file.flush()
	var error:=file.get_error();file.close()
	if error!=OK or FileAccess.get_file_as_string(pending)!=encoded or FileAccess.file_exists(path):return ""
	return path if DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(path))==OK else ""

static func open_revision(id: String) -> Dictionary:
	if not Roster.studio_storage_admitted() or id.length()!=64 or not id.is_valid_hex_number(false) or id!=id.to_lower():return {}
	var file:=FileAccess.open(ROOT+"/"+id+".json",FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:return {}
	var encoded:=file.get_as_text();file.close()
	if encoded.sha256_text()!=id:return {}
	var parser:=JSON.new()
	if parser.parse(encoded)!=OK:return {}
	return validate(parser.data)

static func revisions() -> Array[String]:
	var result: Array[String]=[]
	if not Roster.studio_storage_admitted():return result
	var dir:=DirAccess.open(ROOT)
	if dir==null:return result
	for file: String in dir.get_files():
		if file.get_extension()!="json":continue
		var id:=file.get_basename()
		if not open_revision(id).is_empty():result.append(id)
	result.sort()
	return result
