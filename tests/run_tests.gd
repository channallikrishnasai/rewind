extends SceneTree
## Headless test runner. Run from the project folder:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise.
## Each test is a method named test_*; it returns "" on pass or a failure message.
## Tests may await physics frames; anything added under _world is freed after each test.

const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"interact", &"record", &"rewind", &"toggle_camera",
]
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var _world: Node3D


func _initialize() -> void:
	var failures := 0
	var count := 0
	for m: Dictionary in get_method_list():
		var method_name: String = m.name
		if not method_name.begins_with("test_"):
			continue
		count += 1
		_world = Node3D.new()
		root.add_child(_world)
		var error: String = await call(method_name)
		_release_all_actions()
		_world.free()
		if error.is_empty():
			print("PASS  ", method_name)
		else:
			failures += 1
			printerr("FAIL  ", method_name, ": ", error)
	print("%d/%d tests passed" % [count - failures, count])
	quit(1 if failures > 0 or count == 0 else 0)


# --- helpers ---

func _release_all_actions() -> void:
	for action in REQUIRED_ACTIONS:
		Input.action_release(action)


func _wait_physics(frames: int) -> void:
	for i in frames:
		await physics_frame


## Big floor with its top at y = 0, plus a player standing on it at the origin.
func _spawn_player_on_floor() -> Player:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	_world.add_child(floor_body)
	var player: Player = PLAYER_SCENE.instantiate()
	player.position.y = 0.5
	_world.add_child(player)
	await _wait_physics(30)
	return player


# --- Milestone 0: project setup ---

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
	var ok := node is Node3D and node.get_node_or_null("Player") is Player \
			and node.get_node_or_null("CameraRig") is GameCamera
	node.free()
	return "" if ok else "main scene is missing Player or CameraRig"


# --- Milestone 1: player ---

func test_player_lands_on_floor() -> String:
	var player: Player = await _spawn_player_on_floor()
	if not player.is_on_floor():
		return "player not on floor, y = %.3f" % player.position.y
	return "" if absf(player.position.y) < 0.05 else "player resting at wrong height %.3f" % player.position.y


func test_player_moves_forward() -> String:
	var player: Player = await _spawn_player_on_floor()
	Input.action_press("move_forward")
	await _wait_physics(30)
	Input.action_release("move_forward")
	var p := player.position
	return "" if p.z < -1.0 and absf(p.x) < 0.05 else "expected to move along -Z, got %s" % p


func test_player_moves_relative_to_camera_yaw() -> String:
	var player: Player = await _spawn_player_on_floor()
	var rig := Node3D.new()
	rig.rotation.y = PI / 2.0  # camera turned 90 degrees left: forward is now -X
	_world.add_child(rig)
	player.camera_rig = rig
	Input.action_press("move_forward")
	await _wait_physics(30)
	Input.action_release("move_forward")
	var p := player.position
	return "" if p.x < -1.0 and absf(p.z) < 0.05 else "expected to move along -X, got %s" % p


func test_player_jumps() -> String:
	var player: Player = await _spawn_player_on_floor()
	Input.action_press("jump")
	await _wait_physics(2)
	Input.action_release("jump")
	await _wait_physics(10)
	return "" if player.position.y > 0.3 else "player did not leave the ground, y = %.3f" % player.position.y


# --- Milestone 1: camera ---

func test_camera_modes_change_view() -> String:
	var player: Player = await _spawn_player_on_floor()
	var rig: GameCamera = load("res://scripts/camera/game_camera.gd").new()
	var arm := SpringArm3D.new()
	arm.name = "SpringArm3D"
	rig.add_child(arm)
	rig.target = player
	rig.fixed_yaw_degrees = 45.0
	_world.add_child(rig)
	rig.mode = GameCamera.Mode.FIXED  # set directly so the test never writes user settings
	await process_frame
	if not is_equal_approx(rig.rotation.y, deg_to_rad(45.0)) or arm.spring_length != rig.fixed_distance:
		return "fixed mode did not apply yaw/distance"
	rig.mode = GameCamera.Mode.ORBIT
	await process_frame
	return "" if arm.spring_length == rig.orbit_distance else "orbit mode did not apply distance"
