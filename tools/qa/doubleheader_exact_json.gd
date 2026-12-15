extends Node
# Copy this probe and its scene into an assembled project. Launch the scene
# twice with an isolated XDG_DATA_HOME (add -- cold on the second run).
# This tests the checkpoint encoder, not a played season.
const Store=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner_store.gd")
const Owner=preload("res://src/gameplay/season/successor_dynasty_owner_v1/owner.gd")
const EXACT="03000100010000000000303d"
const BASE_TOKEN="5.684341886080803e-14"
const PATH="user://doubleheader-exact-json-probe.json"

func _fixture() -> Dictionary:
	var workload: float=bytes_to_var(EXACT.hex_decode())
	return {"proof":[workload,{"value":workload}],"paid":workload,
		"quoted":"test \" ["+BASE_TOKEN+"]",BASE_TOKEN:BASE_TOKEN,
		"counts":[12,8,36,644],"numeric_keys":{9:workload}}

func _ready() -> void:
	var fixture:=_fixture()
	var ordinary: Dictionary={"counts":[12,8,36,644],"balance":0,"modifier":1.125}
	var normal:=Store._native_materialize(ordinary)
	var enabled:=Store._native_materialize(ordinary,true)
	var ok: bool=not normal.is_empty() and enabled.get("bytes")==normal.bytes
	ok=ok and not Store._doubleheader_json_numbers({"value":1},{"value":"1"},{})
	ok=ok and not Store._doubleheader_json_numbers({"value":INF},{"value":1.0},{})
	ok=ok and not Store._doubleheader_json_numbers({"value":0.5},{"value":0.6},{})
	var cold: bool=OS.get_cmdline_user_args().has("cold")
	var source: Dictionary=fixture
	var materialized: Dictionary={}
	if cold:
		var prior:=FileAccess.get_file_as_bytes(PATH)
		var decoded: Variant=Owner._bytes_value(prior)
		if not decoded is Dictionary or not Store.Codec.same(decoded,fixture):
			push_error("Cold decode did not retain exact synthetic fixture")
			get_tree().quit(1)
			return
		source=decoded
		materialized=Store._native_materialize(source,true)
		# Parsed counters may re-encode as 12.0 rather than 12. Require
		# exact numeric values and leave the prior on-disk revision untouched.
		ok=ok and FileAccess.get_file_as_bytes(PATH)==prior
		var next_file:=FileAccess.open(PATH+".next",FileAccess.WRITE)
		ok=ok and next_file!=null and next_file.store_buffer(materialized.get("bytes",PackedByteArray()))
		if next_file!=null: next_file.close()
		ok=ok and Store.Codec.same(Owner._bytes_value(FileAccess.get_file_as_bytes(PATH+".next")),fixture)
		# Postseason appends must also re-encode older paid workload unchanged.
		# These are synthetic shapes, not admitted reports or close records.
		var history: Dictionary={"rounds":[source],"offer":{"route":Store.EarnedNamedBase.DOUBLEHEADER_TO_D1}}
		history.cpu_playoffs=[{"fixture":30,"score":[17,12]}]
		var playoff:=Store._native_materialize(history,Store.EarnedNamedBase.doubleheader_d1(history))
		ok=ok and not playoff.is_empty() and Store.Codec.same(playoff.value,history)
		if not playoff.is_empty():
			var closed: Dictionary=Owner._bytes_value(playoff.bytes)
			closed.cpu_close={"bank":39}
			var banked:=Store._native_materialize(closed,Store.EarnedNamedBase.doubleheader_d1(closed))
			ok=ok and not banked.is_empty() and Store.Codec.same(banked.value,closed)
	else:
		var ordinary_fixture:=Store._native_materialize(source)
		if Engine.get_version_info().get("hex")==0x040603:
			ok=ok and ordinary_fixture.is_empty() # Original failure on pinned Godot.
		materialized=Store._native_materialize(source,true)
		var file:=FileAccess.open(PATH,FileAccess.WRITE)
		ok=ok and file!=null and file.store_buffer(materialized.get("bytes",PackedByteArray()))
		if file!=null: file.close()
	ok=ok and not materialized.is_empty() and Store.Codec.same(materialized.value,fixture)
	ok=ok and var_to_bytes(materialized.value.paid).hex_encode()==EXACT
	print("Doubleheader exact synthetic JSON ", "cold reopen and re-encode" if cold else "write", ": ",ok)
	get_tree().quit(0 if ok else 1)
