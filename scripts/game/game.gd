class_name Game
extends Node
## Top-level flow: main menu, rooms, settings, playing a room, pause, room complete.
## Also owns the things that live across rooms: camera, HUD, touch controls, lighting.

var world: TemporalWorld
var room_index := -1
var camera: GameCamera
var hud: Hud
var touch: TouchControls

var _environment: Environment
var _sun: DirectionalLight3D
var _menu_layer: CanvasLayer
var _menu: Control
## What the back button / Esc does on the current screen.
var _back_stack: Array[Callable] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menus must work while the room is paused
	add_child(Sfx.new())
	_build_lighting()
	camera = GameCamera.create()
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(camera)
	hud = Hud.new()
	hud.pause_pressed.connect(show_pause)
	hud.visible = false
	add_child(hud)
	touch = TouchControls.new()
	touch.process_mode = Node.PROCESS_MODE_PAUSABLE
	touch.visible = false
	add_child(touch)
	camera.touch_controls = touch
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 10
	add_child(_menu_layer)
	apply_settings()
	show_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		go_back()
	elif world == null or _menu != null:
		return
	elif event.is_action_pressed("record"):
		world.start_recording()
	elif event.is_action_pressed("rewind"):
		world.rewind()
	elif event.is_action_pressed("interact"):
		world.request_interact()
	elif event.is_action_pressed("reset_room"):
		world.reset_room()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android back button
		go_back()


# --- screens ---

func show_main_menu() -> void:
	_unload_room()
	_back_stack.clear()
	_show(Menus.main_menu(self), func() -> void:
		if OS.get_name() == "Android":
			get_tree().quit())


func show_rooms() -> void:
	_push(Menus.rooms(self))


func show_settings() -> void:
	_push(Menus.settings(self))


func show_pause() -> void:
	if world == null or _menu != null or world.state == TemporalWorld.State.COMPLETE:
		return
	get_tree().paused = true
	_back_stack.clear()
	_show(Menus.pause(self), resume)


func resume() -> void:
	_close_menu()
	_back_stack.clear()
	get_tree().paused = false


## Esc / Android back: leave the current screen, or pause while playing.
func go_back() -> void:
	if _menu == null:
		show_pause()
	elif not _back_stack.is_empty():
		_back_stack.pop_back().call()


## Open a sub-screen; Back returns to whatever was showing before.
func _push(menu: Control) -> void:
	var in_room := world != null and world.state != TemporalWorld.State.COMPLETE
	var previous: Callable = (func() -> void: _reshow_pause()) if in_room else (func() -> void: show_main_menu())
	_show(menu, previous, false)


func _reshow_pause() -> void:
	_back_stack.clear()
	_show(Menus.pause(self), resume)


func _show(menu: Control, on_back: Callable, clear := true) -> void:
	_close_menu()
	if clear:
		_back_stack.clear()
	_back_stack.append(on_back)
	_menu = menu
	_menu_layer.add_child(menu)
	_focus_first_button.call_deferred(menu)


func _close_menu() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null


func _focus_first_button(node: Node) -> void:
	if not is_instance_valid(node):
		return
	for child in node.find_children("*", "Button", true, false):
		var b := child as Button
		if not b.disabled:
			b.grab_focus()
			return


# --- rooms ---

func start_room(index: int) -> void:
	_close_menu()
	_back_stack.clear()
	get_tree().paused = false
	_unload_room()
	room_index = index
	world = Awakening.build_room(index)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.room_completed.connect(_on_room_completed)
	world.message.connect(hud.toast)
	world.recording_changed.connect(_on_recording_changed)
	world.world_reset.connect(camera.snap)
	world.rewound.connect(hud.rewind_effect)
	camera.fixed_yaw_degrees = world.camera_yaw_degrees
	camera.follow(world.player)
	camera.frame_room(world.view_center, world.view_length)
	world.player.camera_rig = camera
	var touch_on := _touch_enabled()
	hud.show_room(world, Awakening.ROOMS[index], touch_on)
	hud.visible = true
	touch.visible = touch_on


func _unload_room() -> void:
	if world:
		remove_child(world)
		world.queue_free()
		world = null
	hud.visible = false
	touch.visible = false


func _on_recording_changed(recording: bool) -> void:
	hud.set_recording(recording)
	if recording:
		hud.record_start()


func _on_room_completed(echoes_used: int, shard: bool) -> void:
	Progress.record_clear(room_index, echoes_used, shard)
	var finished := world
	await get_tree().create_timer(0.9).timeout
	if world == finished and _menu == null:
		touch.visible = false
		_show(Menus.complete(self, room_index, echoes_used, shard), show_rooms)


# --- settings ---

func apply_settings() -> void:
	var low: bool = Settings.get_value("quality", "high") == "low"
	_environment.glow_enabled = not low
	_sun.shadow_enabled = not low
	get_viewport().scaling_3d_scale = 0.75 if low else 1.0
	Engine.max_fps = 30 if low else 60
	if world:
		touch.visible = _touch_enabled()
		hud.set_touch(touch.visible)


func _touch_enabled() -> bool:
	match Settings.get_value("touch", "auto"):
		"on": return true
		"off": return false
	return DisplayServer.is_touchscreen_available()


func _build_lighting() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Palette.NAVY_DEEP
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.4, 0.47, 0.65)
	_environment.ambient_light_energy = 0.7
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.9
	_environment.glow_bloom = 0.05
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-55, 30, 0)
	_sun.light_energy = 0.9
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	add_child(_sun)
