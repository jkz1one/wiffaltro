extends SceneTree
func _initialize() -> void:
	_main.call_deferred()
func _main() -> void:
	var probe: Script=load(get_script().resource_path.get_base_dir().path_join("probe.gd"))
	if probe==null or not probe.can_instantiate():
		quit(4)
		return
	root.add_child(probe.new())
