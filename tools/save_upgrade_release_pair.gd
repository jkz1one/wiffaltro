extends RefCounted
## Release-pair verification only. No file discovery, save access, trust root,
## or write authority. The release caller must supply a baked public key and
## identities measured from the actual artifacts, never from profile data.
## Do not ship or enable this helper until both are wired and independently tested.

const CONTRACT := "wiffaltro:doubleheader-d1:strict-opening-hold:v1"
const ARTIFACTS := ["engine", "pack", "launcher"]


static func _digest(value: Variant) -> bool:
	if not value is String or value.length() != 64:
		return false
	for digit: String in value:
		if not "0123456789abcdef".contains(digit):
			return false
	return true


static func _identity(value: Variant) -> bool:
	if not value is Dictionary or value.size() != ARTIFACTS.size():
		return false
	for artifact: String in ARTIFACTS:
		if not _digest(value.get(artifact)):
			return false
	return true


static func approval_text(old_artifacts: Dictionary, new_artifacts: Dictionary) -> String:
	if not _identity(old_artifacts) or not _identity(new_artifacts) or old_artifacts == new_artifacts:
		return ""
	return JSON.stringify({
		"contract": CONTRACT,
		"platform": "linux-x86_64",
		"from": old_artifacts,
		"to": new_artifacts,
	}, "", true, true)


# Authentication covers exact bytes, direction, platform and fixed contract.
# It is not a shortcut for any of the legacy/new save verification.
static func approved(
	text: String,
	signature: PackedByteArray,
	trusted_key: CryptoKey,
	old_artifacts: Dictionary,
	new_artifacts: Dictionary,
) -> bool:
	if trusted_key == null or not trusted_key.is_public_only() or signature.size() < 256 or signature.size() > 512:
		return false
	var expected := approval_text(old_artifacts, new_artifacts)
	if expected.is_empty() or text != expected:
		return false
	return Crypto.new().verify(HashingContext.HASH_SHA256, expected.sha256_buffer(), signature, trusted_key)
