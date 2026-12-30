extends RefCounted
## Price tuning on a detached real SeasonOwnership ledger. No production
## catalog, eligibility, Career files, or authored reward tables are edited.
const Roster=preload("res://studio/roster_document.gd")
const SCHEMA="wiffaltro-studio-price-v1"
const ROOT="user://studio_price_drafts"
const MAX_BYTES=65536
const MAX_PRICE=500
static var _rows: Dictionary={}
static var _base: String=""

static func catalog()->Dictionary:
	if not _rows.is_empty():return _rows.duplicate(true)
	var source:=SeasonSponsorCatalog.ownership_catalog()
	var result: Dictionary={}
	for id: String in source:
		var authority: Dictionary=source[id]
		var kind: String=authority.get("kind","")
		if kind not in ["gear","sponsor"]:continue
		var row: Dictionary=SeasonGearCatalog.item(id) if kind=="gear" else SeasonSponsorCatalog.item(id)
		# The actual ownership contract is the price authority; never invent an
		# item or silently choose between different authored identities.
		if row.is_empty() or row.get("price")!=authority.get("price") or not row.get("name") is String:return {}
		if not SeasonOwnership._whole(authority.price,0,MAX_PRICE):return {}
		result[id]={"name":row.name,"kind":kind,"price":int(authority.price),"sale":authority.sale,
			"slot":authority.get("slot",""),"rarity":authority.get("rarity",""),
			"effect":str(row.get("effect","")),"status":str(row.get("status","Working"))}
	_rows=result.duplicate(true)
	return result

static func base_id()->String:
	if not _base.is_empty():return _base
	var rows:=catalog()
	if rows.is_empty():return ""
	_base=(SCHEMA+"\n"+JSON.stringify(SeasonSponsorCatalog.ownership_catalog(),"",true)+"\n"+JSON.stringify(rows,"",true)).sha256_text()
	return _base

static func new_document()->Dictionary:
	var id:=base_id()
	return {} if id.is_empty() else {"schema":SCHEMA,"base_id":id,"changes":{}}

static func validate(value: Variant)->Dictionary:
	var rows:=catalog()
	var expected:=base_id()
	if expected.is_empty() or not value is Dictionary or value.size()!=3 or value.get("schema")!=SCHEMA or value.get("base_id")!=expected or not value.get("changes") is Dictionary:return {}
	var changes: Dictionary={}
	for id in value.changes:
		if not id is String or not rows.has(id) or not SeasonOwnership._whole(value.changes[id],0,MAX_PRICE):return {}
		var price:=int(value.changes[id])
		if price!=rows[id].price:changes[id]=price
	return {"schema":SCHEMA,"base_id":expected,"changes":changes}

static func set_price(document: Variant,id: String,price: Variant)->Dictionary:
	var candidate:=validate(document)
	if candidate.is_empty() or not catalog().has(id):return {}
	candidate.changes[id]=price
	return validate(candidate)

static func ownership_catalog(document: Variant)->Dictionary:
	var candidate:=validate(document)
	if candidate.is_empty():return {}
	var source:=SeasonSponsorCatalog.ownership_catalog().duplicate(true)
	for id: String in candidate.changes:
		source[id].price=candidate.changes[id]
	return source

static func _request(bank: SeasonOwnership,op: String,fields: Dictionary)->Dictionary:
	var result: Dictionary={"id":"studio:%d"%bank.revision(),"rev":bank.revision(),"op":op}
	result.merge(fields)
	return result

static func purchase_trial(document: Variant,item_id: String,wins: int,losses: int)->Dictionary:
	# Hypothetical ordinary/Base empty loadout. The real ledger computes
	# normal rewards, price/admission and receipt, but this does not model
	# actual Shop generation, availability, title access or sponsor effects.
	var source:=ownership_catalog(document)
	if source.is_empty() or not catalog().has(item_id) or wins<0 or losses<0 or wins+losses>10:return {}
	var bank:=SeasonOwnership.new(source)
	for i: int in range(wins+losses):
		if not bank.commit(_request(bank,"reward",{"game":i,"win":i<wins})).ok:return {}
	if not bank.commit(_request(bank,"stock",{"offers":{"studio-offer":item_id}})).ok:return {}
	var before:=bank.to_data()
	var command:=_request(bank,"buy",{"offer":"studio-offer","replace":"","discard":[]})
	var quote:=bank.preview(command)
	if bank.to_data()!=before:return {}
	var result: Dictionary={"before":bank.cash(),"price":source[item_id].price,"affordable":quote.ok,
		"error":quote.get("error",""),"after":null,"receipt_paid":null,"resale":null}
	if not quote.ok:return result
	var receipt: Dictionary={}
	if source[item_id].kind=="gear":receipt=quote.after.gear[source[item_id].slot]
	else:
		for active: Dictionary in quote.after.sponsors:
			if active.item==item_id:receipt=active;break
	if receipt.is_empty() or receipt.paid!=source[item_id].price:return {}
	result.after=quote.after.cash;result.receipt_paid=receipt.paid
	# Verify actual receipt-based transaction semantics in the disposable
	# ledger; no record is saved or exported to the game.
	if not bank.commit(command).ok or bank.cash()!=result.after:return {}
	var resale:=bank.preview(_request(bank,"sell",{"receipt":receipt.id,"discard":[]}))
	if resale.ok:result.resale=int(resale.after.cash)-bank.cash()
	return result

static func encode(document: Variant)->String:
	var candidate:=validate(document)
	return "" if candidate.is_empty() else JSON.stringify(candidate,"",true)+"\n"

static func save_revision(document: Variant)->String:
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
