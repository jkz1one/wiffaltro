extends SceneTree

const Gate = preload("res://tools/save_upgrade_installed_gate.gd")
const Pair = preload("res://tools/save_upgrade_release_pair.gd")


func _initialize() -> void:
	quit(0 if _test() else 1)


func _put(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.close()
	return FileAccess.get_file_as_bytes(path) == bytes


func _test() -> bool:
	var crypto := Crypto.new()
	if not Gate.installed_pair().is_empty():
		return false # Standalone runner is not the installed game.
	var signer := crypto.generate_rsa(2048)
	var stranger := crypto.generate_rsa(2048)
	if signer == null or stranger == null:
		return false
	var key := CryptoKey.new()
	var other := CryptoKey.new()
	if key.load_from_string(signer.save_to_string(true), true) != OK 			or other.load_from_string(stranger.save_to_string(true), true) != OK:
		return false
	var root := ProjectSettings.globalize_path("user://pair-" + crypto.generate_random_bytes(8).hex_encode())
	var compat := root.path_join(Gate.COMPAT_DIR)
	if DirAccess.make_dir_recursive_absolute(compat) != OK:
		return false
	var before: Dictionary = {}
	var after: Dictionary = {}
	for artifact: String in Gate.FILES:
		var a := ("old " + artifact).to_utf8_buffer()
		var b := ("new " + artifact).to_utf8_buffer()
		if artifact == "pack":
			b.resize(Gate.CHUNK + 7)
		var filename: String = Gate.FILES[artifact]
		if not _put(compat.path_join(filename), a) or not _put(root.path_join(filename), b):
			return false
		before[artifact] = FileAccess.get_sha256(compat.path_join(filename))
		after[artifact] = FileAccess.get_sha256(root.path_join(filename))
	var approval := compat.path_join(Gate.APPROVAL_FILE)
	var signature := compat.path_join(Gate.SIGNATURE_FILE)
	var text := Pair.approval_text(before, after)
	var proof := crypto.sign(HashingContext.HASH_SHA256, text.sha256_buffer(), signer)
	if not Gate._check_layout(root, key).is_empty() or not _put(approval, text.to_utf8_buffer()) 			or not Gate._check_layout(root, key).is_empty() or not _put(signature, proof):
		return false
	if Gate._check_layout(root, key) != {"from": before, "to": after}:
		return false
	for untrusted: Variant in [null, other, signer]:
		if not Gate._check_layout(root, untrusted).is_empty():
			return false
	for folder: String in [root, compat]:
		for leaf: String in Gate.FILES.values():
			var path := folder.path_join(leaf)
			var previous := FileAccess.get_file_as_bytes(path)
			if not _put(path, PackedByteArray([0])) or not Gate._check_layout(root, key).is_empty() 					or not _put(path, previous):
				return false
	if not _put(signature, PackedByteArray([1])) or not Gate._check_layout(root, key).is_empty() 			or not _put(signature, proof) or not _put(approval, ("x".repeat(2049)).to_utf8_buffer()) 			or not Gate._check_layout(root, key).is_empty():
		return false
	if not _put(approval, text.to_utf8_buffer()) or not Gate._check_layout(root + "/.", key).is_empty():
		return false
	if DirAccess.remove_absolute(compat.path_join(Gate.EXECUTABLE)) != OK 			or not Gate._check_layout(root, key).is_empty():
		return false
	# Same exact bytes behind a link are still not the packaged file.
	var engine := compat.path_join(Gate.EXECUTABLE)
	var alternate := compat.path_join("alternate-engine")
	if not _put(alternate, "old engine".to_utf8_buffer()):
		return false
	if DirAccess.open(compat).create_link(alternate, engine) != OK:
		return false
	if not Gate._check_layout(root, key).is_empty():
		return false
	print("Installed pair gate passed fixed layout, measured bytes, and all refusal cases")
	return true
