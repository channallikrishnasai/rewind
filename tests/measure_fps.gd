extends SceneTree
## Plays each room for a few seconds in a real window and prints the average FPS.
##   godot --path . --script res://tests/measure_fps.gd

func _initialize() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame  # let Game finish _ready before starting rooms
	Engine.max_fps = 0  # uncapped, to see the headroom
	for i in Awakening.count():
		game.start_room(i)
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await create_timer(1.0).timeout
		var frames := Engine.get_frames_drawn()
		var start := Time.get_ticks_msec()
		await create_timer(3.0).timeout
		var fps := (Engine.get_frames_drawn() - frames) * 1000.0 / (Time.get_ticks_msec() - start)
		print("room %d: %.0f fps (uncapped)" % [i + 1, fps])
	quit()
