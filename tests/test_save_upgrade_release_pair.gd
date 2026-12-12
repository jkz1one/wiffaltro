extends SceneTree

const Pair = preload("res://tools/save_upgrade_release_pair.gd")


func _initialize() -> void:
	quit(0 if _test() else 1)


func _test() -> bool:
	var crypto := Crypto.new()
	# Test keys live only in memory. There is no release key in this project.
	var signer := crypto.generate_rsa(2048)
	var stranger := crypto.generate_rsa(2048)
	if signer == null or stranger == null:
		return false
	var release := CryptoKey.new()
	var unrelated := CryptoKey.new()
	if release.load_from_string(signer.save_to_string(true), true) != OK \
			or unrelated.load_from_string(stranger.save_to_string(true), true) != OK:
		return false
	var before := {"engine": "a".repeat(64), "pack": "b".repeat(64), "launcher": "c".repeat(64)}
	var after := {"engine": before.engine, "pack": "d".repeat(64), "launcher": before.launcher}
	var text := Pair.approval_text(before, after)
	var signature := crypto.sign(HashingContext.HASH_SHA256, text.sha256_buffer(), signer)
	if not Pair.approved(text, signature, release, before, after):
		push_error("Exact approved release pair refused")
		return false
	var wrong_contract := text.replace(Pair.CONTRACT, Pair.CONTRACT + "-other")
	var wrong_platform := text.replace("linux-x86_64", "macos-arm64")
	var broken_signature := signature.duplicate()
	broken_signature[0] = broken_signature[0] ^ 1
	var tests := [
		Pair.approved("", signature, release, before, after),
		Pair.approved(text, PackedByteArray(), release, before, after),
		Pair.approved(text, signature, null, before, after),
		Pair.approved(text, signature, signer, before, after),
		Pair.approved(text, signature, unrelated, before, after),
		Pair.approved(text, broken_signature, release, before, after),
		Pair.approved(text + "\n", signature, release, before, after),
		Pair.approved(text, signature, release, after, before),
		Pair.approved(wrong_contract, crypto.sign(HashingContext.HASH_SHA256, wrong_contract.sha256_buffer(), signer), release, before, after),
		Pair.approved(wrong_platform, crypto.sign(HashingContext.HASH_SHA256, wrong_platform.sha256_buffer(), signer), release, before, after),
		not Pair.approval_text(before, before).is_empty(),
	]
	for artifact: String in ["engine", "pack", "launcher"]:
		var changed := before.duplicate()
		changed[artifact] = "0".repeat(64)
		tests.append(Pair.approved(text, signature, release, changed, after))
		changed = after.duplicate()
		changed[artifact] = "0".repeat(64)
		tests.append(Pair.approved(text, signature, release, before, changed))
	var extra := after.duplicate()
	extra.path = "untrusted"
	tests.append(not Pair.approval_text(before, extra).is_empty())
	var malformed := after.duplicate()
	malformed.pack = "G".repeat(64)
	tests.append(not Pair.approval_text(before, malformed).is_empty())
	for i: int in range(tests.size()):
		if tests[i]:
			push_error("Unapproved release pair accepted: test %d" % i)
			return false
	print("Release-pair signature: exact approval passed; %d refusal cases passed" % tests.size())
	return true
