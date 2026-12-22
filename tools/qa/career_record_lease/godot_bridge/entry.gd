extends SceneTree

var fixture: RefCounted

func _initialize() -> void:
	if GDExtensionManager.load_extension("res://careerlease.gdextension") != GDExtensionManager.LOAD_STATUS_OK:
		push_error("Could not load the isolated Career lease extension")
		quit(5)
		return
	fixture = load("res://probe.gd").new() as RefCounted
	if fixture == null:
		quit(6)
		return
	fixture.run(self)
