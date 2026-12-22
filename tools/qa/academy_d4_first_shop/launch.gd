extends SceneTree
func _initialize() -> void:
	_start.call_deferred()
func _start() -> void:
	print("ACADEMY_D4_FIRST_SHOP_STAGE loader_ready")
	var script: Script=load(get_script().resource_path.get_base_dir().path_join("probe.gd"))
	if script==null or not script.can_instantiate():
		quit(4)
		return
	root.add_child(script.new())
