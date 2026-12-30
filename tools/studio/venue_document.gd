extends RefCounted
## Starter-yard authorship on a real detached modern new-club ledger.
## No earned access, currency, actual Career journal, or arbitrary geometry
## injection. The actual geometry/ownership validator remains authoritative.
const Roster=preload("res://studio/roster_document.gd")
const SCHEMA="wiffaltro-studio-yard-v1"
const ROOT="user://studio_yard_drafts"
const SEED=7741
const MAX_BYTES=16384
static var _base: String=""

static func _new_ledger(cleared: bool=false)->ClubAssetLedger:
	# The cleared design is an explicitly hypothetical 190-Credit
	# construction trial. Actual native clearance consumes it; no real
	# Career or season record is created, credited or written.
	var ledger:=ClubAssetLedger.new_club(SEED,[ClubAssetLedger.SALVAGE_CLEAR_PRICE] if cleared else [],[],{})
	if cleared:
		var command: Dictionary={"id":"studio-trial-clear","rev":ledger.revision(),"op":"stadium_salvage_clear","copy":StadiumStock.SALVAGE_COPY,"price_version":ClubAssetLedger.SALVAGE_ORIGIN_VERSION,"through":1}
		if not ledger.commit(command).ok or ledger.balance()!=0:return null
	return ledger

# Workbench inspection over the real three ownership registers. The
# separate specialized fixture kits remain in their own authoring routes.
static func asset_catalog()->Dictionary:
	var result: Dictionary={}
	var ids: Array=StadiumCatalog.ROWS.keys()
	ids.append_array(["ST-111","ST-112"])
	for id: String in ids:
		var row:=StadiumCatalog.item(id)
		if row.is_empty():return {}
		row.authority="standard"
		result[id]=row
	var board:=StadiumScoreboardCatalog.item(StadiumScoreboardCatalog.ELECTRONIC)
	board.authority="scoreboard"
	result[board.id]=board
	for id: String in StadiumWallPieceCatalog.DATA:
		var piece:=StadiumWallPieceCatalog.item(id)
		var parent:=StadiumCatalog.item(piece.material)
		result[id]={"id":id,"name":piece.name,"kind":"copy","authority":"wall-piece",
			"requires":parent.requires,"requirement":parent.requirement,"starter":false,
			"blueprint_price":StadiumWallPieceOwnership.BLUEPRINT_PRICES[piece.material],
			"copy_price":piece.copy_price,"live_units":0,"placement_verified":false,
			"height_m":piece.height_m}
	return result

static func asset_quote(id: String,quantity: int,requirement_trial: bool)->Dictionary:
	# At most twenty hypothetical copies per preview. No wallet, no
	# constructed Career history, no ownership or activation is committed.
	if quantity<1 or quantity>20:return {"ok":false,"error":"Choose 1–20 copies."}
	var row: Dictionary=asset_catalog().get(id,{})
	if row.is_empty():return {"ok":false,"error":"Unknown authored asset."}
	var progress: Dictionary=row.requires.duplicate(true) if requirement_trial else {}
	var ledger:=_new_ledger()
	var stock:=ledger.construction()
	var first: Dictionary={}
	var repeat: Dictionary={}
	match row.authority:
		"wall-piece":
			var pieces:=ledger.wall_pieces()
			first=pieces.quote(id,quantity,"studio-quote-first",progress,stock.capacity_count())
			if first.ok:
				var after:=StadiumWallPieceOwnership.from_data(first.state,stock.capacity_count())
				if after!=null:repeat=after.quote(id,quantity,"studio-quote-repeat",progress,stock.capacity_count())
		"scoreboard":
			var boards:=ledger.scoreboards()
			first=boards.quote(quantity,"studio-quote-first",progress,stock.capacity_count())
			if first.ok:
				var after:=StadiumScoreboardOwnership.from_data(first.state,stock.capacity_count())
				if after!=null:repeat=after.quote(quantity,"studio-quote-repeat",progress,stock.capacity_count())
		_:
			first=stock.quote(id,quantity,progress,"studio-quote-first")
			if first.ok:
				var after:=StadiumStock.from_data(first.state)
				if after!=null:repeat=after.quote(id,quantity,progress,"studio-quote-repeat")
	if not first.get("ok",false):return {"ok":false,"error":first.get("error","Quote unavailable.")}
	# Only display real quote amounts; never expose the hypothetical stock
	# state as a save, entitlement, or actual purchase receipt.
	return {"ok":true,"cost":first.cost,"blueprint_cost":first.blueprint_cost,
		"copy_cost":first.get("copy_cost",first.cost-first.blueprint_cost),
		"style_cost":first.get("style_cost",0),
		"repeat_cost":repeat.cost if repeat.get("ok",false) else -1,
		"repeat_error":repeat.get("error",""),"requirement_trial":requirement_trial}

static func base_id()->String:
	if not _base.is_empty():return _base
	var ledger:=_new_ledger()
	var view:=ledger.view()
	if not view.has("stadium_draft") or not view.has("land"):return ""
	var layout: Dictionary=view.stadium_draft
	_base=(SCHEMA+"\n"+StadiumCatalog.signature()+"\n"+StadiumHomeLayout.geometry(view.land,layout)+"\n"+JSON.stringify(ledger.to_data(),"",true)).sha256_text()
	return _base

static func new_document()->Dictionary:
	var id:=base_id()
	return {} if id.is_empty() else {"schema":SCHEMA,"base_id":id,"cleared":false,"receiver":false,"cone_site":"","chair_site":"","chair_yaw":0}

static func _normalize(value: Variant)->Dictionary:
	var expected:=base_id()
	if expected.is_empty() or not value is Dictionary or value.size()!=7 or value.get("schema")!=SCHEMA or value.get("base_id")!=expected or not value.get("cleared") is bool or not value.get("receiver") is bool or not value.get("cone_site") is String or not value.get("chair_site") is String or not SeasonOwnership._whole(value.get("chair_yaw"),0,270):return {}
	if not value.cone_site.is_empty() and not StadiumStarterLayout.SITES.has(value.cone_site):return {}
	if not value.chair_site.is_empty() and not StadiumStarterLayout.SITES.has(value.chair_site):return {}
	if not value.cone_site.is_empty() and value.chair_site==value.cone_site:return {}
	if int(value.chair_yaw)%90!=0:return {}
	return {"schema":SCHEMA,"base_id":expected,"cleared":value.cleared,"receiver":value.receiver,"cone_site":value.cone_site,"chair_site":value.chair_site,"chair_yaw":int(value.chair_yaw) if not value.chair_site.is_empty() else 0}

static func _ledger_for(document: Dictionary)->ClubAssetLedger:
	var ledger:=_new_ledger(document.cleared)
	if ledger==null:return null
	var view:=ledger.view()
	var layout: Dictionary=view.stadium_draft.duplicate(true)
	# Preserve the complete modern yard, including the fixed car unless
	# the actual detached clearance transaction removed it.
	layout.receiver="starter-v1:ST-079" if document.receiver else ""
	layout.obstacles=[]
	if not document.cone_site.is_empty():layout.obstacles.append({"copy":"starter-v1:ST-001","site":document.cone_site,"yaw":0})
	if not document.chair_site.is_empty():layout.obstacles.append({"copy":"starter-v1:ST-003","site":document.chair_site,"yaw":document.chair_yaw})
	layout.obstacles.sort_custom(func(a: Dictionary,b: Dictionary)->bool:return a.site<b.site)
	var draft: Dictionary={"id":"studio-yard-draft","rev":ledger.revision(),"op":"stadium_draft","layout":layout}
	var quote:=ledger.preview(draft)
	if not quote.ok:
		print("VENUE_DRAFT_REFUSED ",quote.get("error","unknown"));return null
	if quote.get("cost",-1)!=0 or not ledger.commit(draft).ok:return null
	var apply: Dictionary={"id":"studio-yard-apply","rev":ledger.revision(),"op":"stadium_apply","layout":layout,"geometry":ledger._layout_geometry(layout)}
	var approved:=ledger.preview(apply)
	if not approved.ok:
		print("VENUE_APPLY_REFUSED ",approved.get("error","unknown"));return null
	if approved.get("cost",-1)!=0 or not ledger.commit(apply).ok or ledger.balance()!=0:return null
	return ledger

static func validate(value: Variant)->Dictionary:
	var candidate:=_normalize(value)
	if candidate.is_empty() or _ledger_for(candidate)==null:return {}
	return candidate

static func preview(value: Variant)->Dictionary:
	var candidate:=_normalize(value)
	if candidate.is_empty():return {}
	var ledger:=_ledger_for(candidate)
	if ledger==null:return {}
	var snapshot:=StadiumLayoutSnapshot.capture(ledger)
	if snapshot.is_empty() or not StadiumLayoutSnapshot.valid(snapshot) or not StadiumLayoutSnapshot.matches(snapshot,ledger):return {}
	return {"ledger":ledger,"snapshot":snapshot,"layout":ledger.view().stadium_active,"stock":ledger.construction().to_data()}

static func set_placement(value: Variant,receiver: bool,cone_site: String,chair_site: String,chair_yaw: int,cleared: bool=false)->Dictionary:
	var candidate:=_normalize(value)
	if candidate.is_empty():return {}
	candidate.receiver=receiver;candidate.cone_site=cone_site;candidate.chair_site=chair_site;candidate.chair_yaw=chair_yaw;candidate.cleared=cleared
	return validate(candidate)

static func encode(value: Variant)->String:
	var candidate:=validate(value)
	return "" if candidate.is_empty() else JSON.stringify(candidate,"",true)+"\n"

static func save_revision(value: Variant)->String:
	if not Roster.studio_storage_admitted():return ""
	var encoded:=encode(value)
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

static func open_revision(id: String)->Dictionary:
	if not Roster.studio_storage_admitted() or id.length()!=64 or not id.is_valid_hex_number(false) or id!=id.to_lower():return {}
	var file:=FileAccess.open(ROOT+"/"+id+".json",FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:return {}
	var encoded:=file.get_as_text();file.close()
	if encoded.sha256_text()!=id:return {}
	var parser:=JSON.new()
	if parser.parse(encoded)!=OK:return {}
	return validate(parser.data)

static func revisions()->Array[String]:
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

static func field_trial(value: Variant,roster: Variant,player_id: String)->Dictionary:
	var trial:=preview(value)
	if trial.is_empty():return {}
	var state:=Roster.exhibition(roster,player_id)
	if state==null:return {}
	var season:=SeasonState.new()
	season.season_seed=SEED;season.home_property=trial.snapshot
	var fixture: Dictionary={"id":0,"away":1,"home":0,"neutral":false}
	var mounted:=StadiumLayoutSnapshot.for_fixture(season,fixture)
	if mounted.is_empty() or not StadiumLayoutSnapshot.valid(mounted) or not StadiumLayoutSnapshot.matches(mounted,trial.ledger):return {}
	state.stadium=mounted
	return {"state":state,"ledger":trial.ledger}
