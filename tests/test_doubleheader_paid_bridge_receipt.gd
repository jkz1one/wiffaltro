extends SceneTree

const Receipt = preload("res://tools/doubleheader_paid_bridge_receipt.gd")


func _initialize() -> void:
	var pins := {"hold": "1".repeat(64), "previous": "2".repeat(64), "catalog": "3".repeat(64),
		"pages": ["4".repeat(64), "5".repeat(64), "6".repeat(64)]}
	var raw := [
		{"fixture": 1, "request": "a".repeat(64), "report": {"example": 1.1920928955078125e-7}},
		{"fixture": 2, "request": "b".repeat(64), "report": {"example": 0.12345678901234567}},
	]
	var value := pins.duplicate(true)
	value.merge({"kind": Receipt.KIND, "cash": 12, "scores": [[0, 1, 2], [1, 2, 3], [2, 3, 2]],
		"reports_wire": JSON.stringify(raw, "", true, true)})
	if Receipt.inputs(value, pins).size() != 2:
		push_error("Exact bridge receipt input refused")
		quit(1)
		return
	var negative: Array[Dictionary] = []
	for key: String in ["hold", "previous", "catalog", "kind", "pages", "scores", "reports_wire", "cash"]:
		var edit := value.duplicate(true)
		edit.erase(key)
		negative.append(edit)
	for key: String in ["hold", "previous", "catalog"]:
		var edit := value.duplicate(true)
		edit[key] = "f".repeat(64)
		negative.append(edit)
	for wire: String in ["[null,{}]", "[]", "{}"]:
		var edit := value.duplicate(true)
		edit.reports_wire = wire
		negative.append(edit)
	var edit_one := value.duplicate(true)
	edit_one.pages.reverse()
	negative.append(edit_one)
	var edit_two := value.duplicate(true)
	edit_two.scores[1] = [0, 2, 3]
	negative.append(edit_two)
	var edit_three := value.duplicate(true)
	edit_three.reports_wire = JSON.stringify([raw[1], raw[0]])
	negative.append(edit_three)
	var edit_four := value.duplicate(true)
	edit_four.reports_wire = " ".repeat(Receipt.REPORT_LIMIT + 1)
	negative.append(edit_four)
	for i: int in range(negative.size()):
		if not Receipt.inputs(negative[i], pins).is_empty():
			push_error("Invalid receipt passed shape or pin gate: %d" % i)
			quit(1)
			return
	print("Doubleheader bridge receipt: positive and %d refusal cases passed" % negative.size())
	quit(0)
