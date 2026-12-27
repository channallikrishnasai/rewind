extends SceneTree
## Headless test runner. Run from the project folder:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise.
## Each test is a method named test_*; it returns "" on pass or a failure message.
## Tests may await physics frames; anything added under _world is freed after each test.

const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"interact", &"record", &"rewind", &"toggle_camera", &"reset_room", &"pause",
]
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var _world: Node3D


func _initialize() -> void:
	var only := OS.get_environment("TEST")  # optional: run tests whose name contains this
	var failures := 0
	var count := 0
	for m: Dictionary in get_method_list():
		var method_name: String = m.name
		if not method_name.begins_with("test_") or (only != "" and not only in method_name):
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
	floor_body.add_child(Palette.box_shape(Vector3(100, 1, 100)))
	floor_body.position.y = -0.5
	_world.add_child(floor_body)
	var player: Player = PLAYER_SCENE.instantiate()
	player.position.y = 0.5
	_world.add_child(player)
	await _wait_physics(30)
	return player


## A small room: 40 x 40 floor, spawn at the origin, exit far away. `build` adds the rest.
func _make_room(build: Callable) -> TemporalWorld:
	var b := RoomBuilder.new()
	b.floor_rect(-20, 20, 20, -20)
	b.spawn(0, 0)
	b.exit(15, -15)
	build.call(b)
	_world.add_child(b.world)
	await _wait_physics(10)
	return b.world


## A recording that stands still at one spot for `frames` ticks.
func _standing_at(position: Vector3, frames := 30) -> TimelineData:
	var data := TimelineData.new()
	for i in frames:
		data.positions.append(position)
		data.yaws.append(0.0)
	return data


## Record a take of walking forward for `frames` physics frames, then rewind.
func _record_walk(world: TemporalWorld, frames: int) -> void:
	world.start_recording()
	Input.action_press("move_forward")
	await _wait_physics(frames)
	Input.action_release("move_forward")
	await _wait_physics(5)
	world.rewind()
	await _wait_physics(1)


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
	var ok := node is Game
	node.free()
	return "" if ok else "main scene root is not Game"


# --- Milestone 1: player and camera ---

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


func test_camera_modes_change_view() -> String:
	var player: Player = await _spawn_player_on_floor()
	var rig := GameCamera.create()
	var arm: SpringArm3D = rig.get_node("SpringArm3D")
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


# --- Milestone 2/3: the echo system (the required test scenes) ---

func test_echo_repeats_movement() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	world.start_recording()
	Input.action_press("move_forward")
	await _wait_physics(30)
	Input.action_release("move_forward")
	await _wait_physics(10)
	var end_position := world.player.global_position
	var recorded_ticks := world.tick
	world.rewind()
	if world.echo_manager.count() != 1:
		return "expected 1 echo, got %d" % world.echo_manager.count()
	if world.player.global_position.distance_to(world.spawn_position) > 0.01:
		return "rewind did not return the player to spawn"
	var echo: EchoController = world.echo_manager.echoes()[0]
	await _wait_physics(recorded_ticks / 2)
	if echo.position.z > -0.5 or echo.position.z < end_position.z + 0.5:
		return "echo should be part-way along its path, at z = %.2f" % echo.position.z
	await _wait_physics(recorded_ticks)
	if echo.position.distance_to(end_position) > 0.01:
		return "echo ended at %s, recording ended at %s" % [echo.position, end_position]
	return ""


func test_echo_activates_plate() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.plate(&"plate", 0, -6)
		b.door(&"door", 6, -6, [&"plate"]))
	var plate := world.get_interactable(&"plate") as PressurePlate
	var door := world.get_interactable(&"door") as Door
	await _wait_physics(5)
	if plate.pressed:
		return "plate pressed with nobody on it"
	world.echo_manager.add(_standing_at(Vector3(0, 0.05, -6)))
	await _wait_physics(30)
	if not plate.pressed:
		return "echo standing on the plate did not press it"
	return "" if door.is_active() else "door wired to the plate did not open"


func test_two_echoes_on_two_plates() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.plate(&"a", -5, -6)
		b.plate(&"b", 5, -6)
		b.door(&"door", 0, -10, [&"a", &"b"]))
	var door := world.get_interactable(&"door") as Door
	world.echo_manager.add(_standing_at(Vector3(-5, 0.05, -6)))
	await _wait_physics(30)
	if door.open_amount > 0.0:
		return "door opened with only one of its two plates held"
	world.echo_manager.add(_standing_at(Vector3(5, 0.05, -6)))
	await _wait_physics(30)
	return "" if door.is_active() else "door did not open with both plates held"


func test_echo_on_moving_platform() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.platform(&"lift", 0, 0, Vector2(3, 3), Vector3(0, 2, 0), 3.0))
	var lift := world.get_interactable(&"lift") as MovingPlatform
	world.start_recording()
	await _wait_physics(100)  # ride the lift up while recording
	var top_y := world.player.global_position.y
	if top_y < 1.5:
		return "player did not ride the lift up (y = %.2f)" % top_y
	world.rewind()
	var echo: EchoController = world.echo_manager.echoes()[0]
	var worst := 0.0
	for i in 90:
		await physics_frame
		worst = maxf(worst, absf(echo.position.y - lift.top_position_at(world.tick).y))
	if worst > 0.1:
		return "echo drifted from the lift by %.3f m" % worst
	return "" if echo.position.y > 1.5 else "echo did not rise with the lift"


func test_rewind_restores_world() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.lever(&"lever", 1, 1)
		b.door(&"door", 4, -4, [&"lever"])
		b.platform(&"lift", 8, 8, Vector2(2, 2), Vector3(4, 0, 0), 2.0)
		b.shard(&"shard", 0, 0.9, 1.0))
	var lever := world.get_interactable(&"lever") as Lever
	var door := world.get_interactable(&"door") as Door
	var lift := world.get_interactable(&"lift") as MovingPlatform
	var shard := world.get_interactable(&"shard") as MemoryShard
	world.player.global_position = Vector3(0, 0.05, 1.0)  # stand in the shard, next to the lever
	if not world.request_interact():
		return "lever was not in reach"
	await _wait_physics(40)
	if not (lever.on and door.is_active() and shard.collected):
		return "set-up failed: lever %s, door %s, shard %s" % [lever.on, door.is_active(), shard.collected]
	world.rewind()
	if world.tick != 0 or lever.on or door.open_amount != 0.0 or shard.collected:
		return "rewind left state behind: tick %d lever %s door %.2f shard %s" % [world.tick, lever.on, door.open_amount, shard.collected]
	var lift_body := lift.get_child(0) as Node3D
	if lift_body.position != lift.offset_at(0):
		return "lift not back at its start: %s vs %s (child %s)" % [lift_body.position, lift.offset_at(0), lift_body]
	return "" if world.player.global_position.distance_to(world.spawn_position) < 0.01 else "player not back at spawn"


func test_echo_limit_enforced() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	for i in 3:
		await _record_walk(world, 20)
	if world.echo_manager.count() != 3:
		return "expected 3 echoes, got %d" % world.echo_manager.count()
	if world.start_recording():
		return "a 4th recording was allowed"
	return "" if world.echo_manager.count() == 3 and world.state == TemporalWorld.State.PLAYING else "limit broke the state"


func test_interrupted_recording_keeps_earlier_echoes() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	await _record_walk(world, 25)
	var first := world.echo_manager.echoes()[0].data
	var frames_before := first.frame_count()
	var last_before := first.position_at(frames_before - 1)
	# Take 2 is interrupted by falling out of the room.
	world.start_recording()
	await _wait_physics(20)
	world.player.global_position = Vector3(0, -5, 0)
	await _wait_physics(3)
	if world.state != TemporalWorld.State.PLAYING or world.echo_manager.count() != 1:
		return "fall should cancel the take and keep exactly 1 echo (got %d)" % world.echo_manager.count()
	# Take 3 is too short to keep, so it must be dropped without touching echo 1.
	world.start_recording()
	await _wait_physics(3)
	world.rewind()
	if world.echo_manager.count() != 1:
		return "a too-short take was kept"
	var same := first.frame_count() == frames_before and first.position_at(frames_before - 1) == last_before
	return "" if same else "the first echo's recording was changed"


func test_echoes_cleaned_up() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	await _record_walk(world, 20)
	await _record_walk(world, 20)
	if world.echo_manager.get_child_count() != 2:
		return "expected 2 echo nodes"
	world.reset_room()
	if world.echo_manager.count() != 0 or world.echo_manager.get_child_count() != 0:
		return "reset_room left echoes behind"
	await process_frame
	return ""


func test_lever_event_replays_on_same_tick() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.lever(&"lever", 0, -1))
	var lever := world.get_interactable(&"lever") as Lever
	world.start_recording()
	await _wait_physics(20)
	world.request_interact()
	await _wait_physics(1)
	var pulled_on := world.tick
	await _wait_physics(10)
	world.player.global_position = Vector3(10, 0.05, 10)  # walk away so only the echo can pull it
	world.rewind()
	world.player.global_position = Vector3(10, 0.05, 10)
	var replayed_on := -1
	for i in 40:
		await physics_frame
		if lever.on and replayed_on == -1:
			replayed_on = world.tick
	return "" if replayed_on == pulled_on else "pulled on tick %d, replayed on tick %d" % [pulled_on, replayed_on]


func test_timed_lever_turns_itself_off() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.lever(&"lever", 0, -1, 0.5))
	var lever := world.get_interactable(&"lever") as Lever
	world.request_interact()
	await _wait_physics(5)
	if not lever.on:
		return "timed lever did not switch on"
	await _wait_physics(35)
	return "" if not lever.on else "timed lever did not switch off after 0.5 s"


func test_exit_completes_room() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	var result := []
	world.room_completed.connect(func(echoes: int, shard: bool) -> void: result.append([echoes, shard]))
	world.player.global_position = Vector3(15, 0.05, -15)
	await _wait_physics(3)
	if result.size() != 1:
		return "room_completed fired %d times" % result.size()
	return "" if world.state == TemporalWorld.State.COMPLETE else "state is not COMPLETE"


# --- Chapter 1 rooms ---

func test_all_rooms_build_cleanly() -> String:
	for i in Awakening.count():
		var room := Awakening.build_room(i)
		_world.add_child(room)
		await _wait_physics(20)
		if not room.errors.is_empty():
			return "room %d: %s" % [i + 1, ", ".join(room.errors)]
		if not room.player.is_on_floor():
			return "room %d: player does not land at spawn (y = %.2f)" % [i + 1, room.player.global_position.y]
		if room.state != TemporalWorld.State.PLAYING:
			return "room %d: finished on its own" % [i + 1]
		room.free()
	return ""


func test_every_door_opens_when_helped() -> String:
	# In every room: one synthetic echo stands on each plate, one pulls each lever.
	# Every door and bridge must open at some point (timed gates close again, that's fine).
	for i in Awakening.count():
		var room := Awakening.build_room(i)
		_world.add_child(room)
		await _wait_physics(2)
		var doors: Array[Door] = []
		for child in room.get_children():
			if child is PressurePlate:
				room.echo_manager.max_echoes = 99  # the test helpers may exceed the room limit
				room.echo_manager.add(_standing_at(child.global_position + Vector3(0, 0.05, 0)))
			elif child is Lever:
				var pull := _standing_at(room.spawn_position, 10)
				pull.events.append(TimelineEvent.new(5, TimelineEvent.Type.INTERACT, child.temporal_id))
				room.echo_manager.max_echoes = 99
				room.echo_manager.add(pull)
			elif child is Door:
				doors.append(child)
		for door in doors:
			if door.open_amount > 0.0:
				return "room %d: %s is open before anyone helps" % [i + 1, door.temporal_id]
		var opened := {}
		for frame in 60:
			await physics_frame
			for door in doors:
				if door.is_active():
					opened[door.temporal_id] = true
		for door in doors:
			if not opened.has(door.temporal_id):
				return "room %d: %s never opened with every plate held and lever pulled" % [i + 1, door.temporal_id]
		room.free()
	return ""


# --- Full playthroughs: real takes, real rewinds, simulated thumbs ---

## Steer the player toward a point with the normal move actions. Returns true on arrival.
func _walk_to(world: TemporalWorld, target: Vector2, max_frames := 900) -> bool:
	for i in max_frames:
		var p := world.player.global_position
		var d := Vector2(target.x - p.x, target.y - p.z)
		if d.length() < 0.25 or world.state == TemporalWorld.State.COMPLETE:
			_steer(Vector2.ZERO)
			return true
		_steer(d.normalized())
		await physics_frame
	_steer(Vector2.ZERO)
	return false


func _steer(v: Vector2) -> void:
	for pair in [["move_right", v.x], ["move_left", -v.x], ["move_back", v.y], ["move_forward", -v.y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _wait_until(condition: Callable, max_frames := 900) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frame
	return false


func _play_room(index: int) -> TemporalWorld:
	var room := Awakening.build_room(index)
	_watch(room)
	_world.add_child(room)
	await _wait_physics(10)
	return room


func _watch(room: TemporalWorld) -> AnimationWatch:
	var watch := AnimationWatch.new()
	watch.name = "AnimationWatch"
	watch.world = room
	room.add_child(watch)
	return watch


func _finish(room: TemporalWorld, exit: Vector2, echoes: int) -> String:
	if not await _walk_to(room, exit):
		return "could not reach the exit (stuck at %s)" % room.player.global_position
	await _wait_physics(2)
	if room.state != TemporalWorld.State.COMPLETE:
		return "reached the exit but the room did not complete"
	if room.echo_manager.count() != echoes:
		return "used %d echoes, expected %d" % [room.echo_manager.count(), echoes]
	var watch := room.get_node("AnimationWatch") as AnimationWatch
	print("      ", room.name, ": ", watch.summary())
	if echoes > 0 and watch.compared < 60:
		return "echo poses were compared on only %d ticks" % watch.compared
	return watch.problems()


## Watches a room's bodies on every tick, after everything has moved:
##  - each echo's pose must equal the pose the player had on the same tick of that take;
##  - while walking steadily, the lowest boot sole must touch the floor, and a planted foot
##    must not slide (measured against how far the body moved).
class AnimationWatch extends Node:
	const SYNC_TOLERANCE := 0.002  ## radians / metres
	var world: TemporalWorld
	var compared := 0
	var worst_sync := 0.0
	var worst_sync_tick := -1
	var steady_ticks := 0
	var worst_float := 0.0
	var worst_float_at := Vector3.ZERO
	var slip := 0.0  ## planted-foot slide while walking straight or curving gently
	var travel := 0.0
	var pivot_slip := 0.0  ## the same during sharp pivots (body turning faster than 1.5 rad/s)
	var pivot_travel := 0.0
	var _last_yaw := 0.0
	var _takes := {}  # TimelineData -> Array of poses, index = tick
	var _current: Array[PackedFloat32Array] = []
	var _last_soles: Array[Vector3] = []
	var _last_body := Vector3.ZERO
	var _floor_ticks := 0

	func _ready() -> void:
		process_physics_priority = 200  # after the room, the player and the take recorder
		# Signals, not polling: a test may rewind and start the next take in the same frame.
		world.recording_changed.connect(func(on: bool) -> void:
			if on:
				_current = [PackedFloat32Array()])  # tick 0: both start from reset(), not compared
		world.rewound.connect(func() -> void:
			for echo in world.echo_manager.echoes():
				if not _takes.has(echo.data):
					_takes[echo.data] = _current)

	func _physics_process(_delta: float) -> void:
		if world.state == TemporalWorld.State.COMPLETE:
			return
		var recording := world.state == TemporalWorld.State.RECORDING
		if recording and world.tick == _current.size():
			_current.append(world.player.model.pose())
		for echo in world.echo_manager.echoes():
			var poses: Array = _takes.get(echo.data, [])
			var t := world.tick
			if t < 1 or t >= poses.size() or t >= echo.data.frame_count():
				continue
			var mine: PackedFloat32Array = echo._model.pose()
			var theirs: PackedFloat32Array = poses[t]
			for i in mine.size():
				var difference := absf(mine[i] - theirs[i])
				if difference > worst_sync:
					worst_sync = difference
					worst_sync_tick = t
			compared += 1
		_check_feet()

	func _check_feet() -> void:
		var player := world.player
		var model := player.model
		var body := player.global_position
		var soles := model.sole_points()
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		_floor_ticks = _floor_ticks + 1 if player.is_on_floor() else 0
		var steady := _floor_ticks > 20 and speed > 1.5 and model._land < 0.01 and model._move > 0.25
		if steady and _last_soles.size() == soles.size():
			steady_ticks += 1
			var lowest := 0
			for i in soles.size():
				if soles[i].y < soles[lowest].y:
					lowest = i
			if absf(soles[lowest].y - body.y) > worst_float:
				worst_float = absf(soles[lowest].y - body.y)
				worst_float_at = body
			var moved := Vector2(body.x - _last_body.x, body.z - _last_body.z).length()
			var foot := soles[lowest] - _last_soles[lowest]
			var turn := absf(wrapf(player.rotation.y - _last_yaw, -PI, PI)) * 60.0
			if soles[lowest].y - body.y < 0.01 and _last_soles[lowest].y - _last_body.y < 0.01:  # planted on both ticks
				if turn < 1.5:
					slip += Vector2(foot.x, foot.z).length()
					travel += moved
				else:
					pivot_slip += Vector2(foot.x, foot.z).length()
					pivot_travel += moved
		_last_yaw = player.rotation.y
		_last_soles = soles
		_last_body = body

	func problems() -> String:
		if worst_sync > SYNC_TOLERANCE:
			return "echo pose drifted from its take by %.4f on tick %d" % [worst_sync, worst_sync_tick]
		if worst_float > 0.03:
			return "walking foot was %.3f m off the floor at %s" % [worst_float, worst_float_at]
		if travel > 1.0 and slip / travel > 0.08:
			return "planted feet slid %.1f%% of the distance walked" % (100.0 * slip / travel)
		# Full-speed 90-180 degree pivots (rooms 9-20 have many) slide a planted foot about half
		# the distance; the hip twist holding it is capped at 0.7 rad.
		if pivot_travel > 0.5 and pivot_slip / pivot_travel > 0.6:
			return "planted feet slid %.0f%% during sharp turns" % (100.0 * pivot_slip / pivot_travel)
		return ""

	func summary() -> String:
		return "straight %.1f%% of %.1f m, pivots %.0f%% of %.1f m, worst float %.3f m, sync %.5f over %d ticks" % [
			100.0 * slip / maxf(travel, 0.001), travel, 100.0 * pivot_slip / maxf(pivot_travel, 0.001), pivot_travel,
			worst_float, worst_sync, compared]


func test_playthrough_room2_first_echo() -> String:
	var room: TemporalWorld = await _play_room(1)
	var door := room.get_interactable(&"door") as Door
	room.start_recording()
	await _walk_to(room, Vector2(-3, 3))
	await _wait_physics(20)
	room.rewind()
	await _walk_to(room, Vector2(2.5, 0))
	if not await _wait_until(func() -> bool: return door.is_active()):
		return "echo never held the door open"
	await _walk_to(room, Vector2(2.5, -3.5))
	return await _finish(room, Vector2(0, -6.5), 1)


func test_playthrough_room4_timing() -> String:
	var room: TemporalWorld = await _play_room(3)
	var gate := room.get_interactable(&"gate") as Door
	room.start_recording()
	await _walk_to(room, Vector2(-4.3, 6.3))
	await _wait_until(func() -> bool: return room.tick >= 240)  # pull at 4 s
	if not room.request_interact():
		return "lever not in reach"
	await _wait_physics(10)
	room.rewind()
	await _walk_to(room, Vector2(4.5, -2.6))
	if not await _wait_until(func() -> bool: return gate.is_active()):
		return "echo's lever pull never opened the gate"
	await _walk_to(room, Vector2(4.5, -5.5))
	return await _finish(room, Vector2(1, -8), 1)


func test_playthrough_room5_ascent() -> String:
	var room: TemporalWorld = await _play_room(4)
	var bridge := room.get_interactable(&"bridge") as Door
	room.start_recording()
	await _walk_to(room, Vector2(-2, 6))
	if not await _wait_until(func() -> bool: return room.player.global_position.y > 2.4):
		return "the lift never carried the player up"
	await _walk_to(room, Vector2(-4.5, 6))
	await _wait_physics(20)
	room.rewind()
	await _walk_to(room, Vector2(0, -1.4))
	if not await _wait_until(func() -> bool: return bridge.is_active()):
		return "echo on the high plate never raised the bridge"
	await _walk_to(room, Vector2(0, -9.8))
	return await _finish(room, Vector2(0, -12), 1)


func test_playthrough_room8_awakening() -> String:
	var room: TemporalWorld = await _play_room(7)
	var bridge := room.get_interactable(&"bridge") as Door
	var gate := room.get_interactable(&"gate") as Door
	# Take 1: hold the bridge plate.
	room.start_recording()
	await _walk_to(room, Vector2(4.5, 6))
	await _wait_physics(20)
	room.rewind()
	# Take 2: ride the lift and pull the timed lever late, at 9 s.
	room.start_recording()
	await _walk_to(room, Vector2(-2, 0))
	if not await _wait_until(func() -> bool: return room.player.global_position.y > 2.4):
		return "the lift never carried the player up"
	await _walk_to(room, Vector2(-3.9, -1.1))
	await _wait_until(func() -> bool: return room.tick >= 540)
	if not room.request_interact():
		return "lever not in reach from the ledge"
	await _wait_physics(10)
	room.rewind()
	# Live: cross the bridge, wait at the gate, go through when the echo pulls the lever.
	await _walk_to(room, Vector2(0, -2.4))
	if not await _wait_until(func() -> bool: return bridge.is_active()):
		return "bridge never rose"
	await _walk_to(room, Vector2(0, -12.6))
	if room.player.global_position.y < 0:
		return "fell off the bridge"
	if not await _wait_until(func() -> bool: return gate.is_active()):
		return "gate never opened"
	return await _finish(room, Vector2(0, -15.5), 2)


func test_touch_joystick_moves_player_actions() -> String:
	var stick := TouchJoystick.new()
	_world.add_child(stick)
	await process_frame
	var screen := stick.get_viewport_rect().size
	var start := Vector2(200, screen.y - 200)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = start
	touch.pressed = true
	stick._input(touch)  # headless runs do not route screen touches, so feed the stick directly
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = start + Vector2(0, -80)  # push up = forward
	drag.relative = Vector2(0, -80)
	stick._input(drag)  # headless runs do not route screen touches, so feed the stick directly
	await process_frame
	var strength := Input.get_action_strength("move_forward")
	touch.pressed = false
	stick._input(touch)  # headless runs do not route screen touches, so feed the stick directly
	await process_frame
	if strength < 0.5:
		return "dragging up gave move_forward %.2f" % strength
	return "" if Input.get_action_strength("move_forward") == 0.0 else "lifting the finger did not release"


func test_playthrough_room1_wake() -> String:
	var room: TemporalWorld = await _play_room(0)
	await _walk_to(room, Vector2(0, -1.6))
	Input.action_press("move_forward")
	Input.action_press("jump")
	await _wait_physics(3)
	Input.action_release("jump")
	await _wait_physics(30)
	Input.action_release("move_forward")
	if room.player.global_position.y < 0.9:
		return "could not jump onto the ledge (y = %.2f)" % room.player.global_position.y
	return await _finish(room, Vector2(0, -7), 0)


func test_playthrough_room3_two_plates() -> String:
	var room: TemporalWorld = await _play_room(2)
	var door := room.get_interactable(&"door") as Door
	for plate in [Vector2(-4.5, 4), Vector2(4.5, 4)]:
		room.start_recording()
		await _walk_to(room, plate)
		await _wait_physics(20)
		room.rewind()
	await _walk_to(room, Vector2(0, -0.8))
	if not await _wait_until(func() -> bool: return door.is_active()):
		return "two echoes did not open the door"
	await _walk_to(room, Vector2(0, -3.5))
	return await _finish(room, Vector2(-1, -6.5), 2)


func test_playthrough_room6_chain() -> String:
	var room: TemporalWorld = await _play_room(5)
	var door_a := room.get_interactable(&"door_a") as Door
	var door_b := room.get_interactable(&"door_b") as Door
	room.start_recording()
	await _walk_to(room, Vector2(3.5, 5))
	await _wait_physics(20)
	room.rewind()
	room.start_recording()
	await _walk_to(room, Vector2(-3.5, 1.3))
	if not await _wait_until(func() -> bool: return door_a.is_active()):
		return "echo 1 did not open door A"
	await _walk_to(room, Vector2(-3.5, -1.5))
	await _walk_to(room, Vector2(-4, -3.5))
	await _wait_physics(20)
	room.rewind()
	await _walk_to(room, Vector2(-3.5, 1.3))
	await _wait_until(func() -> bool: return door_a.is_active())
	await _walk_to(room, Vector2(-3.5, -1.5))
	await _walk_to(room, Vector2(3.5, -4.7))
	if not await _wait_until(func() -> bool: return door_b.is_active()):
		return "echo 2 did not open door B"
	await _walk_to(room, Vector2(3.5, -7.5))
	return await _finish(room, Vector2(0, -9.5), 2)


func test_playthrough_room7_three_selves() -> String:
	var room: TemporalWorld = await _play_room(6)
	var doors: Array[Door] = [room.get_interactable(&"door_a"), room.get_interactable(&"door_b"), room.get_interactable(&"door_c")]
	# Waypoints: in front of each door, then just past it.
	var fronts: Array[Vector2] = [Vector2(-3.5, 3.3), Vector2(3.5, -2.7), Vector2(-3.5, -8.7)]
	var pasts: Array[Vector2] = [Vector2(-3.5, 0.7), Vector2(3.5, -5.3), Vector2(-3.5, -11.3)]
	var plates: Array[Vector2] = [Vector2(3.5, 6), Vector2(-3.5, -1), Vector2(3.5, -7)]
	for take in 3:
		room.start_recording()
		for d in take:
			await _walk_to(room, fronts[d])
			if not await _wait_until(func() -> bool: return doors[d].is_active()):
				return "take %d: door %d never opened" % [take + 1, d + 1]
			await _walk_to(room, pasts[d])
		await _walk_to(room, plates[take])
		await _wait_physics(20)
		room.rewind()
	for d in 3:
		await _walk_to(room, fronts[d])
		if not await _wait_until(func() -> bool: return doors[d].is_active()):
			return "final run: door %d never opened" % [d + 1]
		await _walk_to(room, pasts[d])
	return await _finish(room, Vector2(0, -13.5), 3)


# --- Rooms 9-20 ---

## Walk to the front of a door, wait for it to open, walk through to `past`.
func _through(room: TemporalWorld, id: StringName, front: Vector2, past: Vector2) -> String:
	var door := room.get_interactable(id) as Door
	await _walk_to(room, front)
	if not await _wait_until(func() -> bool: return door.is_active()):
		return "%s never opened (player at %s)" % [id, room.player.global_position]
	if not await _walk_to(room, past):
		return "could not get through %s" % id
	if room.player.global_position.y < -0.5:
		return "fell while crossing %s" % id
	return ""


## Ride the lift at (-2, z) up to the 2.5 m ledge and step off at `dest`.
func _ride_lift(room: TemporalWorld, lift_z: float, dest: Vector2) -> String:
	await _walk_to(room, Vector2(-2, lift_z))
	if not await _wait_until(func() -> bool: return room.player.global_position.y > 2.4):
		return "the lift never carried the player up"
	await _walk_to(room, dest)
	return "" if room.player.global_position.y > 2.4 else "fell off the ledge"


## Board the ferry at the near edge z_near when it has just arrived, ride it, step off on the far side.
func _ride_ferry(room: TemporalWorld, z_near: float) -> String:
	var ferry := room.get_interactable(&"ferry") as MovingPlatform
	var cycle := int(Awakening.FERRY_PERIOD * TemporalWorld.TICKS_PER_SECOND)
	await _walk_to(room, Vector2(0, z_near + 0.4))
	await _wait_until(func() -> bool: return room.tick % cycle >= cycle - 30, cycle + 30)
	await _walk_to(room, Vector2(0, z_near - 1))
	if not await _wait_until(func() -> bool: return ferry.offset_at(room.tick).z < -4.95, cycle):
		return "the ferry never reached the far side"
	await _walk_to(room, Vector2(0, z_near - 7.6))
	return "" if room.player.global_position.y > -0.5 else "fell into the pit riding the ferry"


func _hold(room: TemporalWorld, plate: Vector2) -> void:
	await _walk_to(room, plate)
	await _wait_physics(20)


func _pull_at(room: TemporalWorld, tick: int) -> String:
	await _wait_until(func() -> bool: return room.tick >= tick, 1300)
	if not room.request_interact():
		return "lever not in reach at %s" % room.player.global_position
	await _wait_physics(10)
	return ""


## Runs steps in order; each returns "" or an error. Stops at the first error.
func _steps(steps: Array[Callable]) -> String:
	for step in steps:
		var error: Variant = await step.call()
		if error is String and error != "":
			return error
	return ""


func test_playthrough_room9_bridge_keepers() -> String:
	var room: TemporalWorld = await _play_room(8)
	room.start_recording()
	await _hold(room, Vector2(-4.5, 5))
	room.rewind()
	room.start_recording()
	var e := await _through(room, &"bridge_a", Vector2(0, 0.4), Vector2(0, -6.6))
	if e: return "take 2: " + e
	await _hold(room, Vector2(-4.5, -8.5))
	room.rewind()
	e = await _through(room, &"bridge_a", Vector2(0, 0.4), Vector2(0, -6.6))
	if e: return e
	e = await _through(room, &"bridge_b", Vector2(3.5, -10.4), Vector2(3.5, -16.6))
	if e: return e
	return await _finish(room, Vector2(3.5, -18.5), 2)


func test_playthrough_room10_short_fuse() -> String:
	var room: TemporalWorld = await _play_room(9)
	room.start_recording()
	await _walk_to(room, Vector2(-4.3, 6.3))
	var e := await _pull_at(room, 240)
	if e: return e
	await _walk_to(room, Vector2(4.3, 6.3))
	e = await _pull_at(room, 480)
	if e: return e
	room.rewind()
	e = await _through(room, &"gate_a", Vector2(3.5, -0.6), Vector2(3.5, -3.4))
	if e: return e
	e = await _through(room, &"gate_b", Vector2(-3.5, -7.6), Vector2(-3.5, -10.4))
	if e: return e
	return await _finish(room, Vector2(0, -13.5), 1)


func test_playthrough_room11_high_and_low() -> String:
	var room: TemporalWorld = await _play_room(10)
	room.start_recording()
	await _hold(room, Vector2(4.5, 6))
	room.rewind()
	room.start_recording()
	var e := await _ride_lift(room, 5.5, Vector2(-4.5, 4.9))
	if e: return e
	e = await _pull_at(room, 600)
	if e: return e
	room.rewind()
	e = await _through(room, &"door", Vector2(0, -1.6), Vector2(0, -4.4))
	if e: return e
	e = await _through(room, &"gate", Vector2(3.5, -6.1), Vector2(3.5, -8.9))
	if e: return e
	return await _finish(room, Vector2(-2, -10), 2)


func test_playthrough_room12_ferry() -> String:
	var room: TemporalWorld = await _play_room(11)
	room.start_recording()
	await _hold(room, Vector2(4.5, 5))
	room.rewind()
	var e := await _ride_ferry(room, -2)
	if e: return e
	e = await _through(room, &"gate", Vector2(0, -10.6), Vector2(0, -13.4))
	if e: return e
	return await _finish(room, Vector2(0, -16), 1)


func test_playthrough_room13_cell_block() -> String:
	var room: TemporalWorld = await _play_room(12)
	room.start_recording()
	await _hold(room, Vector2(-4.5, 5))
	room.rewind()
	room.start_recording()
	var e := await _through(room, &"cell_door", Vector2(3.75, 0.4), Vector2(3.75, -3.2))
	if e: return "take 2: " + e
	await _wait_physics(20)
	room.rewind()
	e = await _through(room, &"door", Vector2(-3.5, -3.6), Vector2(-3.5, -6.4))
	if e: return e
	return await _finish(room, Vector2(0, -12), 2)


func test_playthrough_room14_overlap() -> String:
	var room: TemporalWorld = await _play_room(13)
	room.start_recording()
	await _hold(room, Vector2(4.5, 6))
	room.rewind()
	room.start_recording()
	var e := await _ride_lift(room, 5.5, Vector2(-4.5, 5.5))
	if e: return "take 2: " + e
	await _wait_physics(20)
	room.rewind()
	room.start_recording()
	e = await _through(room, &"door_1", Vector2(3.5, 0.4), Vector2(3.5, -2.4))
	if e: return "take 3: " + e
	await _hold(room, Vector2(-4, -5))
	room.rewind()
	e = await _through(room, &"door_1", Vector2(3.5, 0.4), Vector2(3.5, -2.4))
	if e: return e
	e = await _through(room, &"door", Vector2(0, -6.6), Vector2(0, -9.4))
	if e: return e
	return await _finish(room, Vector2(0, -13.5), 3)


func test_playthrough_room15_far_side() -> String:
	var room: TemporalWorld = await _play_room(14)
	room.start_recording()
	await _hold(room, Vector2(-4.5, 5))
	room.rewind()
	room.start_recording()
	var e := await _through(room, &"bridge", Vector2(0, 0.4), Vector2(0, -6.6))
	if e: return "take 2: " + e
	await _walk_to(room, Vector2(4.3, -7.6))
	e = await _pull_at(room, 480)
	if e: return e
	room.rewind()
	e = await _through(room, &"bridge", Vector2(0, 0.4), Vector2(0, -6.6))
	if e: return e
	e = await _through(room, &"gate", Vector2(-3.5, -11.6), Vector2(-3.5, -14.4))
	if e: return e
	return await _finish(room, Vector2(0, -18), 2)


func test_playthrough_room16_countdown() -> String:
	var room: TemporalWorld = await _play_room(15)
	room.start_recording()
	var e := await _ride_lift(room, 5.5, Vector2(-4.5, 5.5))
	if e: return e
	await _wait_physics(20)
	room.rewind()
	room.start_recording()
	await _walk_to(room, Vector2(4.3, 6.3))
	e = await _pull_at(room, 840)
	if e: return e
	room.rewind()
	e = await _through(room, &"bridge", Vector2(0, -1.6), Vector2(0, -9.6))
	if e: return e
	e = await _through(room, &"gate", Vector2(3.5, -12.6), Vector2(3.5, -15.4))
	if e: return e
	return await _finish(room, Vector2(0, -18), 2)


func test_playthrough_room17_two_jobs() -> String:
	var room: TemporalWorld = await _play_room(16)
	room.start_recording()
	await _walk_to(room, Vector2(-4.5, 5.5))
	await _wait_until(func() -> bool: return room.tick >= 300)
	await _hold(room, Vector2(4.5, 5.5))
	room.rewind()
	var e := await _through(room, &"door_a", Vector2(3.5, 0.4), Vector2(3.5, -2.4))
	if e: return e
	e = await _through(room, &"door_b", Vector2(-3.5, -5.6), Vector2(-3.5, -8.4))
	if e: return e
	return await _finish(room, Vector2(0, -11.5), 1)


func test_playthrough_room18_dependency() -> String:
	var room: TemporalWorld = await _play_room(17)
	var d1 := func() -> String: return await _through(room, &"door_1", Vector2(-3.5, 3.4), Vector2(-3.5, 0.6))
	var d2 := func() -> String: return await _through(room, &"door_2", Vector2(3.5, -2.6), Vector2(3.5, -5.4))
	room.start_recording()
	await _hold(room, Vector2(4.5, 6))
	room.rewind()
	room.start_recording()
	var e: String = await d1.call()
	if e: return "take 2: " + e
	await _hold(room, Vector2(4, -1))
	room.rewind()
	room.start_recording()
	e = await _steps([d1, d2])
	if e: return "take 3: " + e
	await _hold(room, Vector2(-4, -7.5))
	room.rewind()
	e = await _steps([d1, d2, func() -> String: return await _through(room, &"door_3", Vector2(0, -9.6), Vector2(0, -12.4))])
	if e: return e
	return await _finish(room, Vector2(0, -17), 3)


func test_playthrough_room19_ferry_lock() -> String:
	var room: TemporalWorld = await _play_room(18)
	room.start_recording()
	await _hold(room, Vector2(4.5, 5))
	room.rewind()
	room.start_recording()
	var e := await _ride_ferry(room, -2)
	if e: return "take 2: " + e
	await _hold(room, Vector2(-4.5, -11))
	room.rewind()
	e = await _ride_ferry(room, -2)
	if e: return e
	e = await _through(room, &"door", Vector2(3.5, -12.6), Vector2(3.5, -15.4))
	if e: return e
	return await _finish(room, Vector2(0, -18), 2)


func test_playthrough_room20_convergence() -> String:
	var room: TemporalWorld = await _play_room(19)
	var bridge := func() -> String: return await _through(room, &"bridge", Vector2(0, -1.6), Vector2(0, -7.6))
	room.start_recording()
	var e := await _ride_lift(room, 5.5, Vector2(-4.5, 5.5))
	if e: return "take 1: " + e
	await _wait_physics(20)
	room.rewind()
	room.start_recording()
	e = await bridge.call()
	if e: return "take 2: " + e
	await _hold(room, Vector2(-4.5, -10))
	room.rewind()
	room.start_recording()
	e = await _steps([bridge, func() -> String: return await _ride_ferry(room, -13)])
	if e: return "take 3: " + e
	await _hold(room, Vector2(-4.5, -21.5))
	room.rewind()
	e = await _steps([bridge, func() -> String: return await _ride_ferry(room, -13),
			func() -> String: return await _through(room, &"gate", Vector2(0, -21.6), Vector2(0, -24.4))])
	if e: return e
	return await _finish(room, Vector2(0, -26), 3)


## Echoes on a plate, a timed lever and a moving lift at once (room 8): replaying the same
## takes twice must give the same world, tick for tick (objects, platforms, echo positions).
func test_three_objects_replay_identically() -> String:
	var room: TemporalWorld = await _play_room(7)
	room.start_recording()
	await _walk_to(room, Vector2(4.5, 6))
	await _wait_physics(20)
	room.rewind()
	room.start_recording()
	await _walk_to(room, Vector2(-2, 0))
	await _wait_until(func() -> bool: return room.player.global_position.y > 2.4)
	await _walk_to(room, Vector2(-3.9, -1.1))
	await _wait_until(func() -> bool: return room.tick >= 540)
	if not room.request_interact():
		return "lever not in reach"
	await _wait_physics(10)
	room.rewind()
	var first := await _world_states(room, 660)
	room.rewind()  # not recording: a plain replay of the same two echoes
	var second := await _world_states(room, 660)
	var together := 0
	for t in first:
		if not second.has(t):
			return "tick %d missing from the second replay" % t
		if first[t] != second[t]:
			return "replays differ at tick %d:\n  %s\n  %s" % [t, first[t], second[t]]
		if "bridge=1" in first[t] and "gate=1" in first[t]:
			together += 1
	if first.size() < 600:
		return "only %d ticks compared" % first.size()
	if together == 0:
		return "the plate and lever echoes were never active at the same time"
	return ""


## Per tick: every object's state and position, and where each echo stands.
func _world_states(room: TemporalWorld, ticks: int) -> Dictionary:
	var states := {}
	for i in ticks:
		await physics_frame
		var parts: Array[String] = []
		for node in room._interactables:
			var active: bool = node.call("is_active") if node.has_method("is_active") else false
			parts.append("%s=%d@%s" % [node.temporal_id, int(active), node.global_position.snappedf(0.0001)])
		for echo in room.echo_manager.echoes():
			parts.append("echo@%s" % echo.global_position.snappedf(0.0001))
		states[room.tick] = " ".join(parts)
	return states


## A phone call or the home button must pause a running room, not leave a take recording.
func test_game_pauses_when_app_is_backgrounded() -> String:
	var real_settings := Settings.path
	var real_progress := Progress.path
	Settings.path = "user://test_settings.cfg"
	Progress.path = "user://test_progress.cfg"
	var game: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _wait_physics(2)
	game.start_room(0)
	await _wait_physics(5)
	game.world.start_recording()
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var was_paused := paused
	paused = false
	game.queue_free()
	await _wait_physics(2)
	for path in [Settings.path, Progress.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Settings.path = real_settings
	Progress.path = real_progress
	return "" if was_paused else "the room kept running after the app was backgrounded"


func test_stopping_settles_feet_with_steps_not_skating() -> String:
	var material := StandardMaterial3D.new()
	var model := CharacterModel.build(material, material, material)
	root.add_child(model)
	await process_frame  # sole_points() needs the model in the tree
	var dt := 1.0 / 60.0
	for i in 45:  # walk forward, stop mid-stride
		model.animate(Vector3(0, 0, -3.0), true, dt)
	var skate := 0.0
	var highest := 0.0
	var last := model.sole_points()
	for i in 120:  # 2 s standing still
		model.animate(Vector3.ZERO, true, dt)
		var soles := model.sole_points()
		for k in soles.size():
			highest = maxf(highest, soles[k].y)
			if soles[k].y < 0.01 and last[k].y < 0.01:
				skate += Vector2(soles[k].x - last[k].x, soles[k].z - last[k].z).length()
		last = soles
	var spread := absf(model._foot[0]) + absf(model._foot[1]) + absf(model._side[0]) + absf(model._side[1])
	model.queue_free()
	if spread > 0.01:
		return "feet still %.3f m off their standing spots after 2 s" % spread
	if highest < 0.02:
		return "no foot lifted to settle (highest sole %.3f m)" % highest
	if skate > 0.03:
		return "grounded feet skated %.3f m while settling" % skate
	return ""


func test_scenery_is_looks_only_and_off_on_low_quality() -> String:
	var before: String = Settings.get_value("quality", "high")
	Settings.set_value("quality", "high")
	var rich := Awakening.build_room(0)
	Settings.set_value("quality", "low")
	var plain := Awakening.build_room(0)
	Settings.set_value("quality", before)
	var error := ""
	if rich.find_children("City", "", true, false).size() != 1:
		error = "High quality has no skyline"
	elif not plain.find_children("City", "", true, false).is_empty() \
			or not plain.find_children("*", "ReflectionProbe", true, false).is_empty():
		error = "Low quality still builds the extras"
	elif rich.find_children("*", "CollisionShape3D", true, false).size() \
			!= plain.find_children("*", "CollisionShape3D", true, false).size():
		error = "scenery added collision"
	rich.free()
	plain.free()
	return error


func test_adaptive_scale_steps_down_and_back() -> String:
	var base := 0.6
	var down := Game.adaptive_scale(base, base, 34.0)
	if not is_equal_approx(down, 0.54):
		return "34 ms GPU should drop one step, got %s" % down
	var s := base
	for i in 10:
		s = Game.adaptive_scale(s, base, 40.0)
	if not is_equal_approx(s, base * 0.7):
		return "floor should be 70%% of base, got %s" % s
	if Game.adaptive_scale(down, base, 25.0) != down:
		return "inside the 21-30 ms band the scale must hold"
	if not is_equal_approx(Game.adaptive_scale(down, base, 15.0), base) or Game.adaptive_scale(base, base, 10.0) != base:
		return "a light frame climbs back up but never above base"
	return ""


func test_render_scale_keeps_phones_under_a_megapixel() -> String:
	var phone := Game.render_scale(2408 * 1080, true, false)
	if absf(phone - 0.56) > 0.02:
		return "2408x1080 phone should render 3D at ~0.56, got %.2f" % phone
	if Game.render_scale(2408 * 1080, true, true) >= phone:
		return "Low must render fewer pixels than High"
	if Game.render_scale(960 * 540, true, false) != 1.0 or Game.render_scale(2560 * 1440, false, false) != 1.0:
		return "small phone screens and PCs keep full resolution"
	return ""


func test_progress_saves_best_and_shard() -> String:
	var real_path := Progress.path
	Progress.path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	var error := ""
	if Progress.is_cleared(0) or Progress.best_echoes(0) != -1:
		error = "fresh progress is not empty"
	Progress.record_clear(0, 3, true)
	Progress.record_clear(0, 1, false)
	Progress.record_clear(0, 2, false)
	if error == "" and not (Progress.is_cleared(0) and Progress.best_echoes(0) == 1 and Progress.has_shard(0)):
		error = "expected cleared, best 1, shard kept; got %s, %d, %s" % [Progress.is_cleared(0), Progress.best_echoes(0), Progress.has_shard(0)]
	if error == "" and (Progress.first_unfinished(8) != 1 or Progress.is_cleared(1)):
		error = "next unfinished room should be room 2"
	if error == "" and not (Progress.unlocked_in_order(1) and not Progress.unlocked_in_order(2)):
		error = "rooms must unlock in order"
	var on_disk := ConfigFile.new()
	on_disk.load(Progress.path)
	if error == "" and on_disk.get_value("room_0", "best_echoes", -1) != 1:
		error = "progress was not written to disk"
	var pars: Array[int] = [0, 1]
	if error == "" and Progress.score(pars) != 100 + 25:  # room 1: best 1 echo over par 0, memory found
		error = "score should be 125, got %d" % Progress.score(pars)
	Progress.record_clear(1, 1, false)
	if error == "" and Progress.score(pars) != 125 + 150:
		error = "room 2 at par should add 150, got %d" % Progress.score(pars)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	Progress.path = real_path
	return error


func test_username_is_cleaned() -> String:
	for pair: Array in [["  Ada_99 ", "Ada_99"], ["a<b>c;drop", "abcdrop"], ["Ünïcode-Name", "Ünïcode-Name"],
			["01234567890123456789", "0123456789012345"]]:
		if Settings.clean_username(pair[0]) != pair[1]:
			return "%s -> %s, expected %s" % [pair[0], Settings.clean_username(pair[0]), pair[1]]
	return ""


func test_hints_name_the_right_controls() -> String:
	for i in Awakening.count():
		var hint: String = Awakening.ROOMS[i].hint
		for names: Dictionary in [Hud.KEY_NAMES, Hud.TOUCH_NAMES]:
			var text := hint.format(names)
			if "{" in text:
				return "room %d hint has an unknown control name: %s" % [i + 1, text]
		if "R)" in hint or "WASD" in hint:
			return "room %d hint names a keyboard key directly" % [i + 1]
	return ""


func test_orbit_swipe_ignores_fingers_on_buttons() -> String:
	var touch_controls := TouchControls.new()
	_world.add_child(touch_controls)
	var rig := GameCamera.create()
	rig.touch_controls = touch_controls
	_world.add_child(rig)
	await process_frame
	rig.set_mode(GameCamera.Mode.ORBIT)
	var jump: TouchScreenButton = touch_controls._buttons["jump"]
	var on_button := jump.position + Vector2.ONE * 64.0 * jump.scale.x
	var free_spot := Vector2(touch_controls.get_viewport().get_visible_rect().size.x * 0.6, 200)
	var results: Array[float] = []
	for start: Vector2 in [on_button, free_spot]:
		var yaw := rig._orbit_yaw
		var press := InputEventScreenTouch.new()
		press.index = 1
		press.position = start
		press.pressed = true
		rig._unhandled_input(press)
		var drag := InputEventScreenDrag.new()
		drag.index = 1
		drag.position = start + Vector2(-100, 0)
		drag.relative = Vector2(-100, 0)
		rig._unhandled_input(drag)
		press.pressed = false
		rig._unhandled_input(press)
		results.append(absf(rig._orbit_yaw - yaw))
	Settings.set_camera_mode(GameCamera.Mode.FIXED)
	rig.queue_free()
	touch_controls.queue_free()
	if results[0] > 0.0:
		return "a drag starting on JUMP turned the camera"
	return "" if results[1] > 0.1 else "a swipe on free screen did not turn the camera"


func test_echo_animates_recorded_lever_pull() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.lever(&"lever", 0, -1))
	world.start_recording()
	await _wait_physics(20)
	world.request_interact()
	await _wait_physics(30)
	world.rewind()
	var echo: EchoController = world.echo_manager.echoes()[0]
	var pulled_at: int = echo.data.events[0].tick
	await _wait_until(func() -> bool: return world.tick >= pulled_at)
	if echo._model._interact <= 0.0:
		return "echo did not play its interact motion when replaying the pull"
	return ""


func test_player_landing_is_detected() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	var hits: Array[float] = []
	world.player.landed.connect(func(s: float) -> void: hits.append(s))
	world.player.global_position = Vector3(0, 3.0, 0)
	await _wait_physics(90)
	if hits.is_empty():
		return "no landing after a 3 m fall"
	return "" if hits[0] > 0.3 else "landing strength too small: %.2f" % hits[0]


func test_plate_shows_echo_vs_player() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.plate(&"plate", 0, -3))
	var plate := world.get_interactable(&"plate") as PressurePlate
	world.start_recording()
	await _walk_to(world, Vector2(0, -3))
	await _wait_physics(10)
	world.rewind()
	await _wait_until(func() -> bool: return plate.pressed)
	if plate._color != Palette.ECHO_BLUE:
		return "plate held by an echo should glow echo blue"
	await _walk_to(world, Vector2(0, -3))
	await _wait_physics(3)
	return "" if plate._color == Palette.CYAN else "plate held by the player should glow cyan"


func test_camera_sits_at_arm_length() -> String:
	var rig := GameCamera.create()
	_world.add_child(rig)
	await process_frame
	await process_frame
	var camera := rig.get_node("SpringArm3D").get_child(0) as Camera3D
	var distance := camera.global_position.distance_to(rig.global_position)
	rig.queue_free()
	return "" if distance > 5.0 else "camera is %.2f m from the rig; the arm should hold it at its length" % distance


func test_feet_stay_planted_while_walking_and_turning() -> String:
	var world: TemporalWorld = await _make_room(func(_b: RoomBuilder) -> void: pass)
	var watch := _watch(world)
	Input.action_press("move_forward", 0.5)  # walk
	await _wait_physics(90)
	Input.action_press("move_forward", 1.0)  # run
	await _wait_physics(90)
	Input.action_press("move_right")  # curve
	await _wait_physics(60)
	_release_all_actions()
	await _wait_physics(30)
	if watch.steady_ticks < 150:
		return "only %d ticks of steady walking were checked" % watch.steady_ticks
	var points := world.player.model.sole_points()
	for foot in 2:
		var low := minf(points[foot * 2].y, points[foot * 2 + 1].y) - world.player.global_position.y
		if absf(low) > 0.03:
			return "after stopping a foot is %.3f m off the floor" % low
	print("      ", watch.summary())
	return watch.problems()


func test_echo_pose_matches_take_tick_for_tick() -> String:
	var world: TemporalWorld = await _make_room(func(b: RoomBuilder) -> void:
		b.lever(&"lever", 0, -4))
	var watch := _watch(world)
	world.start_recording()
	Input.action_press("move_forward")
	await _wait_physics(40)
	Input.action_press("jump")
	await _wait_physics(2)
	Input.action_release("jump")
	await _wait_physics(10)
	Input.action_release("move_forward")
	await _walk_to(world, Vector2(0.3, -3.2))
	await _wait_physics(10)
	world.request_interact()
	await _wait_physics(30)
	Input.action_press("move_left")
	await _wait_physics(40)
	_release_all_actions()
	await _wait_physics(20)
	world.rewind()
	var echo: EchoController = world.echo_manager.echoes()[0]
	await _wait_until(func() -> bool: return world.tick >= echo.data.frame_count())
	if watch.compared < 150:
		return "compared only %d ticks" % watch.compared
	print("      ", watch.summary())
	return watch.problems()
