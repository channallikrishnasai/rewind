extends SceneTree
## Records a gameplay video of the real game driven by real input (movement keys, R, Q, E,
## jump), using Godot's Movie Maker mode:
##   godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 --script res://tests/record_video.gd
## Shows: walk, run, sharp turns, stopping, idle, a jump (room 1, close camera); a full solve
## with the rewind cinematic (room 2); three takes whose echoes hold three doors together (room 7).
## Uses its own settings/progress files so your real ones are untouched.

var game: Game


func _initialize() -> void:
	Settings.path = "user://video_settings.cfg"
	Progress.path = "user://video_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	Settings.set_value("touch", "off")
	Settings.set_value("camera_mode", GameCamera.Mode.FIXED)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(150)  # main menu

	# --- Room 1: movement, seen close up ---
	game.start_room(0)
	await _frames(140)  # title card
	game.camera.set_mode(GameCamera.Mode.ORBIT)
	game.camera.orbit_distance = 5.0
	game.camera._orbit_pitch = deg_to_rad(-20.0)
	await _walk_to(Vector2(-3.0, 4.5), 0.4)  # slow walk
	await _walk_to(Vector2(-3.0, 0.5), 0.4)
	await _walk_to(Vector2(3.5, 0.5), 1.0)  # run
	await _walk_to(Vector2(3.5, 5.0), 1.0)  # sharp turn
	await _walk_to(Vector2(-1.0, 3.0), 0.7)
	await _frames(100)  # stop and idle
	await _walk_to(Vector2(0.0, 1.0), 0.6)
	_steer(Vector2(0, -1), 1.0)
	_tap("jump")
	await _frames(40)  # up onto the ledge
	await _walk_to(Vector2(3.5, -5.5), 0.8)  # memory shard
	await _walk_to(Vector2(0.0, -7.0), 0.8)  # exit
	await _frames(200)  # room clear screen

	# --- Room 2: record, rewind cinematic, the echo holds the door ---
	game.start_room(1)
	await _frames(140)
	_tap("record")
	await _walk_to(Vector2(-3.0, 3.0), 1.0)
	await _frames(40)
	_tap("rewind")
	await _frames(150)  # the cinematic plays in full
	await _walk_to(Vector2(2.5, 0.0), 1.0)
	await _frames(30)
	await _walk_to(Vector2(2.5, -3.5), 1.0)
	await _walk_to(Vector2(-3.5, -6.5), 1.0)  # shard
	await _walk_to(Vector2(0.0, -6.5), 1.0)
	await _frames(200)

	# --- Room 7: three takes, then three echoes hold three doors at once ---
	game.start_room(6)
	await _frames(140)
	var fronts: Array[Vector2] = [Vector2(-3.5, 3.3), Vector2(3.5, -2.7), Vector2(-3.5, -8.7)]
	var pasts: Array[Vector2] = [Vector2(-3.5, 0.7), Vector2(3.5, -5.3), Vector2(-3.5, -11.3)]
	var plates: Array[Vector2] = [Vector2(3.5, 6), Vector2(-3.5, -1), Vector2(3.5, -7)]
	var doors: Array[Door] = [game.world.get_interactable(&"door_a"), game.world.get_interactable(&"door_b"),
			game.world.get_interactable(&"door_c")]
	for take in 3:
		_tap("record")
		for d in take:
			await _walk_to(fronts[d], 1.0)
			await _until(func() -> bool: return doors[d].is_active())
			await _walk_to(pasts[d], 1.0)
		await _walk_to(plates[take], 1.0)
		await _frames(25)
		_tap("rewind")
		await _frames(140)
	for d in 3:
		await _walk_to(fronts[d], 1.0)
		await _until(func() -> bool: return doors[d].is_active())
		await _walk_to(pasts[d], 1.0)
	await _walk_to(Vector2(0, -13.5), 1.0)
	await _frames(220)
	quit()


## Steer toward a floor point (x, z) with the movement keys, the way a player would.
func _walk_to(target: Vector2, strength: float, max_frames := 900) -> void:
	for i in max_frames:
		if game.world == null or game.world.state == TemporalWorld.State.COMPLETE:
			break
		var p := game.world.player.global_position
		var d := Vector2(target.x - p.x, target.y - p.z)
		if d.length() < 0.25:
			break
		_steer(d.normalized(), strength)
		await physics_frame
	_steer(Vector2.ZERO, 0.0)


## Presses the movement keys for a world-space direction, undoing the camera's turn.
func _steer(world_direction: Vector2, strength: float) -> void:
	var yaw := game.camera.global_rotation.y
	var local := Vector3(world_direction.x, 0, world_direction.y).rotated(Vector3.UP, -yaw) * strength
	for pair in [["move_right", local.x], ["move_left", -local.x], ["move_back", local.z], ["move_forward", -local.z]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


## One press and release of an action, sent through the input system (like a key).
func _tap(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await physics_frame
	await physics_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _until(condition: Callable, max_frames := 600) -> void:
	for i in max_frames:
		if condition.call():
			return
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame
