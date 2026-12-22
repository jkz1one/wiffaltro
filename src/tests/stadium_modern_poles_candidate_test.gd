extends Node
## Synthetic funds only, no save I/O or rendering.

var _failed: bool = false


func _ready() -> void:
	var credits: Array = []
	var progress: Array = []
	for i: int in range(20):
		credits.append(1000)
		progress.append({"seasons": 1, "wins": 5})
	var ledger: ClubAssetLedger = ClubAssetLedger.new_club(37, credits, progress)
	var bought: Dictionary = ledger.commit({
		"id": "synthetic-poles", "rev": ledger.revision(), "op": "stadium_buy",
		"item": "ST-037", "quantity": 5, "price_version": StadiumPurchases.LIGHT_VERSION,
		"through": 20, "progress_through": 20
	})
	_expect(bought.ok, "five distinct paid copies")
	var layout: Dictionary = ledger.view().stadium_active
	var sites: Array = StadiumYardLightModels.SITES.keys()
	sites.sort()
	var complete: Dictionary = {}
	for i: int in range(4):
		layout.lights.append({"copy": "purchase:synthetic-poles:%d" % i, "site": sites[i]})
		if i < 2:
			continue
		_expect(ledger.commit({
			"id": "draft-%d" % i, "rev": ledger.revision(), "op": "stadium_draft", "layout": layout
		}).ok, "modern draft applies without legacy rewrite")
		_expect(ledger.commit({
			"id": "apply-%d" % i, "rev": ledger.revision(), "op": "stadium_apply",
			"layout": layout, "geometry": StadiumHomeLayout.geometry("backyard", layout)
		}).ok, "modern layout applied")
		var before: String = JSON.stringify(ledger.to_data(), "", true, true)
		var entry: Dictionary = StadiumLayoutSnapshot.capture(ledger)
		var captured: Dictionary = StadiumSurfaceNightLayout.capture(ledger)
		_expect(entry.layout.version == 40 and StadiumLayoutSnapshot.matches(entry, ledger),
			"authentic current layout retained")
		_expect(captured.is_empty() == (i == 2), "requires four installed, not four owned")
		_expect(JSON.stringify(ledger.to_data(), "", true, true) == before, "capture is read-only")
		if i == 3 and not captured.is_empty():
			complete = captured
			_expect(captured.candidate_version == 4 and ClubCareer.same(captured.entry, entry),
				"distinct current envelope preserves exact entry")
			_expect(StadiumSurfaceNightLayout.valid(JSON.parse_string(JSON.stringify(captured)), ledger),
				"candidate survives numeric JSON roundtrip")
	if not complete.is_empty():
		var distorted: Dictionary = complete.duplicate(true)
		distorted.entry.layout.lights[0].copy = "purchase:synthetic-poles:4"
		_expect(StadiumSurfaceNightLayout.candidate_shape(distorted) and not StadiumSurfaceNightLayout.valid(distorted, ledger),
			"authentic structure cannot replace a paid prefix placement")
		distorted = complete.duplicate(true)
		distorted.entry.layout.lights[0].site = distorted.entry.layout.lights[1].site
		_expect(not StadiumSurfaceNightLayout.candidate_shape(distorted), "duplicate sites rejected")
		_expect(not StadiumSurfaceNightSnapshot._composition(complete.entry),
			"structural eligibility does not enable production night")
	if not _failed:
		print("WORKSHOP_MODERN_FOUR_POLE_CANDIDATE_PASS")
	get_tree().quit(int(_failed))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		_failed = true
		printerr("WORKSHOP_MODERN_FOUR_POLE_FAIL: ", label)
