extends RefCounted

func run(tree: SceneTree) -> void:
	var root := ProjectSettings.globalize_path("res://CareerBridgeFixture")
	if OS.get_cmdline_user_args() == PackedStringArray(["worker"]):
		var owner := CareerLeaseFixture.owned(root)
		var reader := CareerLeaseFixture.worker(root)
		var writer := CareerLeaseFixture.acquire(root)
		if owner or not reader or writer:
			tree.quit(2)
		else:
			print("GODOT_BRIDGE_WORKER_READ_ONLY")
			tree.quit()
		return
	if CareerLeaseFixture.owned(root) or CareerLeaseFixture.acquire(root.get_base_dir()) or not CareerLeaseFixture.acquire(root) or not CareerLeaseFixture.owned(root):
		push_error("Owner/invalid-root check failed")
		tree.quit(3)
		return
	var file := FileAccess.open(root.path_join("fixture-owner-write"),FileAccess.WRITE)
	if file == null:
		tree.quit(7)
		return
	file.store_string("isolated mode probe")
	file.close()
	if FileAccess.get_unix_permissions(root.path_join("fixture-owner-write"))!=384:
		push_error("The normal Godot writer did not create a private file")
		tree.quit(8)
		return
	var child := OS.execute_with_pipe(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://entry.gd", "--", "worker"], false)
	if child.is_empty():
		tree.quit(4)
		return
	var deadline := Time.get_ticks_msec() + 5000
	while OS.is_process_running(child.pid) and Time.get_ticks_msec() < deadline:
		await tree.create_timer(0.015).timeout
	var answer: String = child.stdio.get_as_text()
	if OS.is_process_running(child.pid) or not answer.contains("GODOT_BRIDGE_WORKER_READ_ONLY") or not CareerLeaseFixture.owned(root):
		push_error("Worker failed: %s" % answer)
		tree.quit(4)
		return
	print("GODOT_BRIDGE_OWNER_AND_WORKER_PASS")
	tree.quit()
