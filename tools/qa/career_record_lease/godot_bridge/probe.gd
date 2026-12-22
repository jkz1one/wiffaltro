extends RefCounted

const SLOT: String = "wiffaltro-installed-career-v1.json"

func _put(path: String, payload: String) -> bool:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f == null: return false
	f.store_string(payload)
	f.close()
	return true

func _recovery(root: String) -> bool:
	var primary := root.path_join(SLOT)
	var previous := primary+".bak"
	var stage := primary+".tmp"
	if not _put(primary,"exact primary") or not _put(previous,"exact backup") or not _put(stage,"held stage"):
		return false
	var probe: String=ClassDB.class_call_static(&"CareerLeaseFixture",&"recover",root,"--career-recovery-probe-v1")
	if not probe.begins_with("0\n") or FileAccess.get_file_as_string(stage)!="held stage":
		return false
	if CareerLeaseFixture.recover(root,"--career-recovery-archive-v1="+probe.trim_prefix("0\n").strip_edges()+"0")!="3\n":
		return false
	if not _put(stage,"superseded held stage") or CareerLeaseFixture.recover(root,"--career-recovery-archive-v1="+probe.trim_prefix("0\n").strip_edges())!="3\n":
		return false
	probe=CareerLeaseFixture.recover(root,"--career-recovery-probe-v1")
	if not probe.begins_with("0\n") or CareerLeaseFixture.recover(root,"--career-recovery-archive-v1="+probe.trim_prefix("0\n").strip_edges())!="0\narchived\n":
		return false
	if FileAccess.file_exists(stage) or FileAccess.get_file_as_string(primary)!="exact primary" or FileAccess.get_file_as_string(previous)!="exact backup":
		return false
	var names:=DirAccess.get_files_at(root)
	var held:=0
	for name in names:
		if name.ends_with("-primary.stage") and FileAccess.get_file_as_string(root.path_join(name))=="superseded held stage":
			held+=1
	if held!=1 or DirAccess.remove_absolute(primary)!=OK:
		return false
	probe=CareerLeaseFixture.recover(root,"--career-backup-probe-v1")
	if not probe.begins_with("0\n") or CareerLeaseFixture.recover(root,"--career-restore-missing-v1="+probe.trim_prefix("0\n").strip_edges())!="0\nrestored\n":
		return false
	return FileAccess.get_file_as_string(primary)=="exact backup" and FileAccess.get_file_as_string(previous)=="exact backup"

func run(tree: SceneTree) -> void:
	var root := ProjectSettings.globalize_path("res://CareerBridgeFixture")
	if OS.get_cmdline_user_args() == PackedStringArray(["worker"]):
		var owner := CareerLeaseFixture.owned(root)
		var reader := CareerLeaseFixture.worker(root)
		var writer := CareerLeaseFixture.acquire(root)
		if owner or not reader or writer or CareerLeaseFixture.recover(root,"--career-backup-probe-v1")!="3\n":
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
	if not _recovery(root):
		push_error("The isolated native recovery transaction did not preserve the committed files")
		tree.quit(9)
		return
	print("GODOT_BRIDGE_OWNER_AND_WORKER_PASS")
	print("GODOT_BRIDGE_EXACT_RECOVERY_PASS")
	tree.quit()
