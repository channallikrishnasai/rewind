extends SceneTree
## Captures the game's showcase screenshots, driven through the real game (real recordings,
## rewinds and echoes, no staged props). Needs a real window (not --headless):
##   godot --path . --script res://tests/screenshot_rooms.gd -- <output folder>
## Uses its own settings/progress files so your real ones are untouched.

var game: Game
var out := ""


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	Settings.path = "user://screenshot_settings.cfg"
	Progress.path = "user://screenshot_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	Settings.set_value("touch", "off")
	Settings.set_value("camera_mode", GameCamera.Mode.FIXED)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)

	# 1. Main menu over the live room.
	await _frames(90)
	await _save("01_main_menu")

	# 2. Third-person gameplay view.
	game.start_room(2)
	_clean()
	_orbit(4.2, -14.0)
	await _walk(Vector3(-2.5, 0.05, 2.0), 50)
	await _save("02_gameplay")

	# 3. Recording starts: energy pulse, floor answers, suit lights go blue.
	game.world.start_recording()
	await _frames(9)
	await _save("03_recording")

	# 4. Rewind: violet distortion, player re-forms, echo builds up.
	await _walk(Vector3(-4.5, 0.05, 4.0), 50)
	await _walk(Vector3(-4.5, 0.05, 1.0), 50)
	game.world.rewind()  # plays the rewind cinematic: the take runs backwards to the start
	await _frames(14)
	await _save("04_rewind")
	await _frames(10)
	await _save("04b_rewind_late")
	_skip()

	# 5. Three holographic echoes (room 7), each a real recorded take.
	game.start_room(6)
	_clean()
	for target: Vector3 in [Vector3(-2.0, 0.05, 4.5), Vector3(0.0, 0.05, 3.5), Vector3(2.0, 0.05, 4.5)]:
		game.world.start_recording()
		await _walk(target, 40)
		await _frames(10)
		game.world.rewind()
		_skip()
	_orbit(5.5, -22.0)
	game.world.player.global_position = Vector3(0, 0.05, 6.2)
	await _frames(70)
	await _save("05_three_echoes")

	# 6. Pressure plate held by an echo, door open (room 2).
	game.start_room(1)
	_clean()
	game.world.start_recording()
	await _walk(Vector3(-3, 0.05, 3), 60)
	await _frames(10)
	game.world.rewind()
	_skip()
	await _walk(Vector3(1.5, 0.05, 1.6), 50)
	game.camera.set_mode(GameCamera.Mode.FIXED)  # top-down: echo, plate and open door in one frame
	await _frames(40)
	await _save("06_plate_and_door")

	# 7. Riding the lift (room 5).
	game.start_room(4)
	_clean()
	var lift := game.world.get_interactable(&"lift") as MovingPlatform
	game.world.player.global_position = lift.top_position_at(game.world.tick) + Vector3(0, 0.1, 0)
	_orbit(6.0, -12.0)
	game.camera._orbit_yaw = deg_to_rad(35.0)
	await _frames(150)
	await _save("07_moving_platform")

	# 8. Room clear with the memory fragment (room 2).
	game.camera.set_mode(GameCamera.Mode.FIXED)
	game.start_room(1)
	_clean()
	game.world.start_recording()
	await _walk(Vector3(-3, 0.05, 3), 60)
	await _frames(10)
	game.world.rewind()
	_skip()
	await _walk(Vector3(1.5, 0.05, 0.5), 40)
	await _walk(Vector3(-3.5, 0.05, -6.5), 70)
	await _walk(Vector3(0, 0.05, -6.5), 40)
	await _frames(18)
	await _save("08a_room_clear_moment")
	await _frames(80)
	await _save("08b_room_clear_screen")

	# 9. Settings.
	game.show_main_menu()
	await _frames(10)
	game.show_settings()
	await _frames(30)
	await _save("09_settings")

	# 9b. Rooms list and leaderboard, with some rooms cleared.
	for i in 9:
		Progress.record_clear(i, Awakening.ROOMS[i].par + (1 if i == 4 else 0), i % 3 != 2)
	Settings.set_value("username", "Subject_001")
	game.show_main_menu()
	await _frames(10)
	game.show_rooms()
	await _frames(30)
	await _save("09b_rooms")
	game.show_main_menu()
	await _frames(10)
	game.show_leaderboard()
	await _frames(30)
	await _save("09c_leaderboard")

	# 10. Phone layout.
	Settings.set_value("touch", "on")
	game.start_room(3)
	await _frames(120)
	await _save("10_mobile")
	Settings.set_value("touch", "off")

	# Character close-up: player beside a real echo.
	Settings.set_value("touch", "off")
	game.start_room(1)
	_clean()
	game.world.start_recording()
	await _walk(Vector3(-1.2, 0.05, 4.0), 40)
	await _frames(5)
	game.world.rewind()
	_skip()
	_orbit(2.6, -10.0)
	game.camera._orbit_yaw = deg_to_rad(20.0)
	await _walk(Vector3(0.4, 0.05, 4.6), 20)
	await _frames(60)
	await _save("11_character")

	# Stride: side view of the player running (real movement, feet planted by IK).
	game.start_room(0)
	_clean()
	_orbit(3.4, -8.0)
	game.world.player.global_position = Vector3(-3.0, 0.05, 3.0)
	Input.action_press("move_right", 0.55)  # walk across the view, seen from the side
	await _frames(45)
	await _save("12_stride")
	await _frames(9)
	await _save("12b_stride")
	Input.action_release("move_right")

	# Every room from the default puzzle camera.
	for i in Awakening.count():
		game.start_room(i)
		await _frames(140)
		await _save("room_%d" % (i + 1))
	quit()


## Hides the room title card and hint text so showcase shots show the scene, not tutorial text.
func _clean() -> void:
	if game.hud._intro_tween:
		game.hud._intro_tween.kill()
	game.hud._intro.modulate.a = 0.0
	game.hud._hint.visible = false
	game.hud._keys.visible = false


## Ends the rewind cinematic at once (the script drives the world directly, like a skip).
func _skip() -> void:
	if game._cinematic:
		game._end_rewind_cinematic()


func _orbit(distance: float, pitch_degrees: float) -> void:
	game.camera.set_mode(GameCamera.Mode.ORBIT)
	game.camera.orbit_distance = distance
	game.camera._orbit_pitch = deg_to_rad(pitch_degrees)


## Moves the player in a straight line over `frames` physics ticks (recorded like real walking).
func _walk(to: Vector3, frames: int) -> void:
	var player := game.world.player
	var from := player.global_position
	var heading := Vector3(to.x - from.x, 0, to.z - from.z)
	if heading.length() > 0.01:
		player.rotation.y = atan2(-heading.x, -heading.z)
	for f in frames:
		player.global_position = from.lerp(to, (f + 1.0) / frames)
		player.velocity = heading / (frames / 60.0)
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
