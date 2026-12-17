extends SceneTree
## Saves screenshots of the menus, every room, the touch layout and the room-clear screen.
## Needs a real window (not --headless):
##   godot --path . --script res://tests/screenshot_rooms.gd -- <output folder>
## Uses its own settings/progress files so your real ones are untouched.

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	Settings.path = "user://screenshot_settings.cfg"
	Progress.path = "user://screenshot_progress.cfg"
	Settings.set_value("touch", "off")
	Settings.set_value("camera_mode", GameCamera.Mode.FIXED)
	var game: Game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(30)
	await _save(out.path_join("00_menu.png"))
	game.show_rooms()
	await _frames(5)
	await _save(out.path_join("01_rooms.png"))
	for i in Awakening.count():
		game.start_room(i)
		await _frames(40)
		await _save(out.path_join("room_%d.png" % (i + 1)))
	Settings.set_value("touch", "on")
	game.start_room(1)
	await _frames(40)
	await _save(out.path_join("02_touch.png"))
	# Rewind effect mid-way, with the new echo materialising.
	game.world.start_recording()
	await _frames(10)
	var from := game.world.player.global_position
	for f in 60:  # walk (not teleport) so the echo's floor trail shows its path
		game.world.player.global_position = from.lerp(Vector3(-3, 0.05, 3), f / 59.0)
		await physics_frame
	await _frames(20)
	game.world.rewind()
	await _frames(8)
	await _save(out.path_join("04_rewind_fx.png"))
	await _frames(40)
	await _save(out.path_join("05_after_rewind.png"))
	game.camera.set_mode(GameCamera.Mode.ORBIT)
	game.camera._orbit_pitch = deg_to_rad(-18.0)
	game.camera.orbit_distance = 3.2
	game.world.player.global_position = Vector3(-1.5, 0.05, 1.5)
	await _frames(40)
	await _save(out.path_join("06_close.png"))
	game.camera.orbit_distance = 5.0
	game.camera.set_mode(GameCamera.Mode.FIXED)
	game.world.player.global_position = Vector3(0, 0.05, -6.5)  # step into the exit
	await _frames(25)
	await _save(out.path_join("07_clear.png"))
	await _frames(60)
	game._show(Menus.complete(game, 1, 1, true), game.show_rooms)
	await _frames(5)
	await _save(out.path_join("03_complete.png"))
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
