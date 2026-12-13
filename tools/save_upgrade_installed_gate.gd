extends RefCounted
## Measures an installed pair before a strict legacy read. This does not
## launch a worker, grant a verified career, or authorize a save write.
const Pair = preload("save_upgrade_release_pair.gd")

const EXECUTABLE := "Wiffaltro.x86_64"
const RELEASE_KEY := "res://save_compat/doubleheader_d1_public.pem"
const COMPAT_DIR := "save-compat/doubleheader-d1-v1"
const APPROVAL_FILE := "approval.json"
const SIGNATURE_FILE := "approval.sig"
const FILES := {"engine": EXECUTABLE, "pack": "Wiffaltro.pck", "launcher": "Wiffaltro"}
const MAX_ARTIFACT_BYTES := 2 * 1024 * 1024 * 1024
const CHUNK := 512 * 1024


# No arguments from game UI, save data, environment or a caller-provided
# identity. A build without a bundled release key uses strict verification.
static func installed_pair() -> Dictionary:
	if not OS.has_feature("linux") or not OS.has_feature("x86_64"):
		return {}
	var executable := OS.get_executable_path()
	if not executable.is_absolute_path() or executable.get_file() != EXECUTABLE:
		return {}
	var key_bytes := _read_small(RELEASE_KEY, 8192)
	if key_bytes.is_empty():
		return {}
	var trusted_key := CryptoKey.new()
	if trusted_key.load_from_string(key_bytes.get_string_from_utf8(), true) != OK:
		return {}
	return _check_layout(executable.get_base_dir(), trusted_key)


static func _check_layout(install: String, trusted_key: CryptoKey) -> Dictionary:
	if trusted_key == null or not trusted_key.is_public_only() or not install.is_absolute_path():
		return {}
	if not _directory_path(install):
		return {}
	var compat := install.path_join(COMPAT_DIR)
	if not _directory_path(compat):
		return {}
	# The detached signature must be outside the measured PCK so that release
	# packaging can sign the final artifacts without changing their digests.
	var approval := _regular_leaf(compat, APPROVAL_FILE)
	var signature_path := _regular_leaf(compat, SIGNATURE_FILE)
	if approval.is_empty() or signature_path.is_empty():
		return {}
	var text := _read_small(approval, 2048).get_string_from_utf8()
	var signature := _read_small(signature_path, 512)
	if text.is_empty() or signature.size() < 256:
		return {}
	var before := _measure(compat)
	var after := _measure(install)
	if not Pair.approved(text, signature, trusted_key, before, after):
		return {}
	return {"from": before, "to": after}


static func _directory_path(path: String) -> bool:
	if path.simplify_path() != path or path == "/":
		return false
	var parent := path.get_base_dir()
	while path != parent:
		var dir := DirAccess.open(parent)
		if dir == null or dir.is_link(path.get_file()) or not dir.dir_exists(path.get_file()):
			return false
		path = parent
		parent = path.get_base_dir()
	return path == "/"


static func _regular_leaf(directory: String, leaf: String) -> String:
	var dir := DirAccess.open(directory)
	if dir == null or dir.is_link(leaf) or not dir.file_exists(leaf) or dir.dir_exists(leaf):
		return ""
	return directory.path_join(leaf)


static func _read_small(path: String, maximum: int) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 1 or file.get_length() > maximum:
		return PackedByteArray()
	var expected := file.get_length()
	var bytes := file.get_buffer(expected)
	return bytes if bytes.size() == expected and file.get_length() == expected else PackedByteArray()


static func _measure(directory: String) -> Dictionary:
	var measured: Dictionary = {}
	for artifact: String in FILES:
		var path := _regular_leaf(directory, FILES[artifact])
		if path.is_empty():
			return {}
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return {}
		var remaining := file.get_length()
		if remaining <= 0 or remaining > MAX_ARTIFACT_BYTES:
			return {}
		var length := remaining
		var hash := HashingContext.new()
		if hash.start(HashingContext.HASH_SHA256) != OK:
			return {}
		while remaining > 0:
			var want := mini(CHUNK, remaining)
			var bytes := file.get_buffer(want)
			if bytes.size() != want or hash.update(bytes) != OK:
				return {}
			remaining -= want
		if file.get_length() != length:
			return {}
		measured[artifact] = hash.finish().hex_encode()
	return measured
