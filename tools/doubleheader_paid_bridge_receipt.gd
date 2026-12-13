extends RefCounted
## The versioned proof transport for a migrated Doubleheader D1 opening round.
## A parsed receipt is untrusted evidence. The caller must verify the old
## checkpoint under its original engine and the CPU receipts under the
## corrected engine, derive the scores and cash, and own the native revision.
## This script never reads a profile, awards money, or commits a save.

const Pair = preload("save_upgrade_release_pair.gd")
const KIND := "installed-doubleheader-d1-opening-epoch-v1"
const REPORT_LIMIT := 2_000_000
const FIELDS := ["kind", "hold", "previous", "pages", "catalog", "reports_wire", "scores", "cash"]


static func _keys(value: Variant, names: Array) -> bool:
	if not value is Dictionary or value.size() != names.size():
		return false
	for name: String in names:
		if not value.has(name):
			return false
	return true


static func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == int(value)


# 'pins' is obtained from the approved, strictly verified source and package,
# never from the receipt itself. Scores and cash remain hints pending replay.
static func inputs(receipt: Variant, pins: Dictionary) -> Array:
	if not _keys(receipt, FIELDS) or not _keys(pins, ["hold", "previous", "pages", "catalog"]):
		return []
	if receipt.kind != KIND:
		return []
	for label: String in ["hold", "previous", "catalog"]:
		if not Pair._digest(pins[label]) or receipt[label] != pins[label]:
			return []
	if pins.hold == pins.previous or not pins.pages is Array or pins.pages.size() != 3 or receipt.pages != pins.pages:
		return []
	var seen: Dictionary = {}
	for digest: Variant in pins.pages:
		if not Pair._digest(digest) or seen.has(digest):
			return []
		seen[digest] = true
	if not receipt.scores is Array or receipt.scores.size() != 3 or not _whole(receipt.cash, 0, 10000):
		return []
	for i: int in range(3):
		var row: Variant = receipt.scores[i]
		if not row is Array or row.size() != 3 or not _whole(row[0], i, i) \
				or not _whole(row[1], 0, 10000) or not _whole(row[2], 0, 10000) or row[1] == row[2]:
			return []
	var wire: Variant = receipt.reports_wire
	if not wire is String or wire.is_empty() or wire.length() > REPORT_LIMIT or wire.to_utf8_buffer().size() > REPORT_LIMIT:
		return []
	var reports: Variant = JSON.parse_string(wire)
	if not reports is Array or reports.size() != 2:
		return []
	for j: int in range(2):
		var row: Variant = reports[j]
		if not _keys(row, ["fixture", "request", "report"]) or not _whole(row.fixture, j + 1, j + 1) \
				or not Pair._digest(row.request) or not row.report is Dictionary or row.report.is_empty():
			return []
	return reports
