extends SceneTree
## Headless test runner. Run from the project folder:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise.
## Each test is a method named test_*; it returns "" on pass or a failure message.

const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"interact", &"record", &"rewind",
]


func _initialize() -> void:
	var failures := 0
	var count := 0
	for m: Dictionary in get_method_list():
		var method_name: String = m.name
		if not method_name.begins_with("test_"):
			continue
		count += 1
		var error: String = call(method_name)
		if error.is_empty():
			print("PASS  ", method_name)
		else:
			failures += 1
			printerr("FAIL  ", method_name, ": ", error)
	print("%d/%d tests passed" % [count - failures, count])
	quit(1 if failures > 0 or count == 0 else 0)


func test_physics_tick_is_60() -> String:
	var ticks: int = ProjectSettings.get_setting("physics/common/physics_ticks_per_second")
	return "" if ticks == 60 else "expected 60 physics ticks, got %d" % ticks


func test_renderer_is_mobile() -> String:
	var method: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	return "" if method == "mobile" else "expected mobile renderer, got %s" % method


func test_input_actions_have_keys() -> String:
	for action in REQUIRED_ACTIONS:
		if not InputMap.has_action(action):
			return "missing input action: %s" % action
		if InputMap.action_get_events(action).is_empty():
			return "input action has no key bound: %s" % action
	return ""


func test_main_scene_loads() -> String:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var packed := load(path) as PackedScene
	if packed == null:
		return "could not load main scene: %s" % path
	var node := packed.instantiate()
	var ok := node is Node3D
	node.free()
	return "" if ok else "main scene root is not Node3D"
