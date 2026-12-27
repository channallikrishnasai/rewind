class_name Game
extends Node
## Top-level flow: main menu, rooms, settings, playing a room, pause, room complete.
## Also owns the things that live across rooms: camera, HUD, touch controls, lighting.

var world: TemporalWorld
var room_index := -1
var camera: GameCamera
var hud: Hud
var touch: TouchControls
var play_games := PlayGames.new()

var _environment: Environment
var _sun: DirectionalLight3D
var _menu_layer: CanvasLayer
var _menu: Control
## Decorative room behind the main menu, with echoes walking loops.
var _backdrop: TemporalWorld
const BACKDROP_LOOP_TICKS := 1200
## What the back button / Esc does on the current screen.
var _back_stack: Array[Callable] = []
var _cinematic: Tween
var _cinematic_tick := 0
var _base_scale := 1.0  ## render_scale() for this screen and quality; adaptive_scale() drops below it
var _gpu_ms := PackedFloat32Array()  ## this second's GPU frame times


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menus must work while the room is paused
	add_child(Sfx.new())
	add_child(play_games)
	if OS.is_debug_build() and OS.has_feature("mobile"):
		add_child(PerfLog.new())
	if OS.has_feature("mobile"):
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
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
	if _cinematic and _cinematic.is_running() and event.is_pressed() and not event.is_echo():
		_end_rewind_cinematic()  # any key or tap skips it; the press then works as normal
	if event.is_action_pressed("pause"):
		go_back()
	elif world == null or _menu != null:
		return
	elif event.is_action_pressed("record"):
		world.start_recording()
	elif event.is_action_pressed("rewind"):
		world.rewind()
	elif event.is_action_pressed("interact"):
		world.request_interact()  # the body reaches on the tick the pull is applied
	elif event.is_action_pressed("reset_room"):
		world.reset_room()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android back button
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or (
			what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile")):
		if _cinematic:
			_end_rewind_cinematic()
		show_pause()  # a call or the home button: never come back to a running take


# --- screens ---

func show_main_menu() -> void:
	_unload_room()
	_show_backdrop()
	_back_stack.clear()
	_show(Menus.main_menu(self), func() -> void:
		if OS.get_name() == "Android":
			get_tree().quit())


func show_rooms() -> void:
	_push(Menus.rooms(self))


func show_settings() -> void:
	_push(Menus.settings(self))


func show_leaderboard() -> void:
	_push(Menus.leaderboard(self))


func show_credits() -> void:
	_push(Menus.credits(self))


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
	# Fade and drift in (usable at once: the animation adds no input delay).
	menu.modulate.a = 0.0
	menu.position.y = 14.0
	var tween := create_tween().set_parallel()
	tween.tween_property(menu, "modulate:a", 1.0, 0.22)
	tween.tween_property(menu, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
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
	_hide_backdrop()
	camera.mode = Settings.get_camera_mode()
	room_index = index
	world = Awakening.build_room(index)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.room_completed.connect(_on_room_completed)
	world.message.connect(hud.toast)
	world.recording_changed.connect(_on_recording_changed)
	world.world_reset.connect(camera.snap)
	world.rewound.connect(_on_rewound)
	camera.fixed_yaw_degrees = world.camera_yaw_degrees
	camera.follow(world.player)
	_frame_for_screen()
	world.player.camera_rig = camera
	world.player.landed.connect(func(strength: float) -> void: camera.shake(0.03 + 0.05 * strength))
	var touch_on := _touch_enabled()
	hud.show_room(world, Awakening.ROOMS[index], touch_on)
	hud.intro(index + 1, Awakening.ROOMS[index].title)
	hud.visible = true
	touch.visible = touch_on


func _unload_room() -> void:
	if _cinematic:
		_cinematic.kill()
		_cinematic = null
		hud.cinematic(false)
	if world:
		remove_child(world)
		world.queue_free()
		world = null
	hud.visible = false
	touch.visible = false


func _on_recording_changed(recording: bool) -> void:
	hud.set_recording(recording)
	world.player.model.set_recording(recording)
	if recording:
		hud.record_start()
		Haptics.buzz(40)
		# Energy pulse from the player, and the floor grid answers.
		world.player.model.pulse(Palette.ECHO_BLUE)
		world.add_child(Effects.ring(Palette.ECHO_BLUE, 7.0, 0.7, world.player.position + Vector3.UP * 0.05))
		world.add_child(Effects.burst(Palette.ECHO_BLUE, 20, 0.7, world.player.position + Vector3.UP * 0.6, 0.4))
		_pulse_floor(Palette.ECHO_BLUE, 1.6)


func _on_rewound() -> void:
	Haptics.buzz(70)
	camera.shake(0.05)
	if world.rewound_from > 20 and world.echo_manager.count() > 0:
		_play_rewind_cinematic(world.rewound_from)
		return
	hud.rewind_effect()
	camera.kick(8.0, 0.6)
	_reform_player()


## Rewind cinematic: the room freezes at tick 0 while every echo visibly runs back along its
## recording to the start (legs and all, in reverse) under letterbox bars and a time code.
## Then the player re-forms where they all meet. Only visual: the timeline is already reset
## and stays frozen until the end, so no puzzle timing changes. Any input skips it.
func _play_rewind_cinematic(from_tick: int) -> void:
	var seconds := clampf(0.6 + from_tick / 60.0 * 0.06, 0.7, 1.6)
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.visible = false
	hud.rewind_effect(seconds)
	hud.cinematic(true)
	hud.set_timecode(from_tick / 60.0)
	camera.kick(10.0, seconds + 0.3)
	var echoes := world.echo_manager.echoes()
	camera.set_wide(true)
	camera.track(echoes[echoes.size() - 1])  # the take that just ended
	for echo in echoes:
		echo.show_tick(from_tick)
	_cinematic_tick = from_tick
	_cinematic = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_cinematic.tween_method(_rewind_to, float(from_tick), 0.0, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cinematic.tween_callback(_end_rewind_cinematic)


## Steps every echo back one tick at a time (so its legs really walk the path backwards).
func _rewind_to(value: float) -> void:
	var target := int(round(value))
	while _cinematic_tick > target:
		_cinematic_tick -= 1
		for echo in world.echo_manager.echoes():
			echo.show_tick(maxi(_cinematic_tick, 1))
	hud.set_timecode(value / 60.0)


func _end_rewind_cinematic() -> void:
	if _cinematic:
		_cinematic.kill()
		_cinematic = null
	if world == null:
		return
	camera.set_wide(false)
	for echo in world.echo_manager.echoes():
		echo.show_tick(0)  # back in step with the timeline at tick 0
	world.set_physics_process(true)
	world.player.set_physics_process(true)
	world.player.visible = true
	camera.track(world.player)
	hud.cinematic(false)
	_reform_player()


## The player re-forms at the start in violet; the floor flushes violet and settles.
func _reform_player() -> void:
	world.player.model.pulse(Palette.VIOLET)
	world.add_child(Effects.ring(Palette.VIOLET, 4.0, 0.6, world.player.position + Vector3.UP * 0.05))
	world.add_child(Effects.burst(Palette.VIOLET, 24, 0.8, world.player.position + Vector3.UP * 0.9, 0.5))
	_pulse_floor(Palette.VIOLET, 1.4)


## The floor grid flares in a colour and fades back to its normal cyan.
func _pulse_floor(color: Color, strength: float) -> void:
	var floor_material := RoomBuilder.shared_floor_material()
	var tween := create_tween().set_parallel()
	tween.tween_method(func(c: Color) -> void: floor_material.set_shader_parameter("line_color", c), color, Palette.CYAN, 0.8)
	tween.tween_method(func(v: float) -> void: floor_material.set_shader_parameter("line_strength", v), strength, 0.35, 0.8) \
			.set_ease(Tween.EASE_OUT)


func _on_room_completed(echoes_used: int, shard: bool) -> void:
	Progress.record_clear(room_index, echoes_used, shard)
	play_games.submit(Progress.score(Awakening.pars()))
	var finished := world
	# Celebrate: white flash, sparks from the player, camera eases in, a long buzz.
	hud.flash(Palette.WHITE, 0.5, 0.9)
	var at := world.player.position + Vector3.UP * 0.9
	world.add_child(Effects.burst(Palette.WHITE, 50, 1.2, at, 0.4))
	world.add_child(Effects.burst(Palette.CYAN, 40, 1.4, at, 0.6))
	create_tween().tween_property(camera, "fixed_distance", camera.fixed_distance * 0.8, 0.9) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Haptics.buzz(180)
	await get_tree().create_timer(0.9).timeout
	if world == finished and _menu == null:
		touch.visible = false
		_show(Menus.complete(self, room_index, echoes_used, shard), show_rooms)


# --- main menu backdrop ---

func _show_backdrop() -> void:
	if _backdrop:
		return
	_backdrop = Awakening.build_room(0)
	_backdrop.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_backdrop)
	_backdrop.player.controls_enabled = false
	_backdrop.player.position = Vector3(-0.6, 0.05, 1.6)
	_backdrop.player.rotation.y = 0.5  # stands idle, watching its echoes
	# Three past selves pacing loops of different sizes: a quiet preview of the idea.
	for i in 3:
		var data := TimelineData.new()
		var center := Vector3([-2.0, 1.8, 0.0][i], 0.05, [3.0, 0.5, -2.5][i])
		var radius: float = [1.4, 1.8, 1.1][i]
		for t in BACKDROP_LOOP_TICKS:
			var a := TAU * t / BACKDROP_LOOP_TICKS * (2 + i) * (-1 if i == 1 else 1)
			data.positions.append(center + Vector3(cos(a), 0, sin(a)) * radius)
			var heading := Vector3(-sin(a), 0, cos(a)) * (-1 if i == 1 else 1)
			data.yaws.append(atan2(-heading.x, -heading.z))
		_backdrop.echo_manager.add(data)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0, 0.5)
	_backdrop.add_child(pivot)
	camera.follow(pivot)
	camera.mode = GameCamera.Mode.FIXED  # menu shot only; the saved choice returns in start_room
	camera.fixed_pitch_degrees = -32.0
	camera.frame_room(pivot.position, 13.0)
	hud.visible = false


func _hide_backdrop() -> void:
	if _backdrop:
		remove_child(_backdrop)
		_backdrop.queue_free()
		_backdrop = null


func _process(delta: float) -> void:
	if OS.has_feature("mobile"):
		_adapt_resolution()
	if _backdrop and not get_tree().paused:
		camera.fixed_yaw_degrees += delta * 5.0
		if _backdrop.tick >= BACKDROP_LOOP_TICKS:
			_backdrop.reset_world()


# --- settings ---

func apply_settings() -> void:
	var low: bool = Settings.get_value("quality", "high") == "low"
	_environment.glow_enabled = not low
	_environment.fog_enabled = not low
	_sun.shadow_enabled = not low
	# ACES film response and a light colour grade, with the other PC and browser extras.
	# The browser renderer turns this blue palette purple under ACES, so it stays on Filmic.
	var rich := Scenery.enabled()
	var aces := rich and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES if aces else Environment.TONE_MAPPER_FILMIC
	_environment.tonemap_exposure = 1.35 if aces else 1.0
	_environment.ambient_light_energy = 1.15 if aces else 0.8  # ACES darkens the shadows
	_environment.adjustment_enabled = rich
	_environment.adjustment_contrast = 0.97
	_environment.adjustment_saturation = 0.88
	var window := DisplayServer.window_get_size()
	# Browsers get the phone pixel budget: a laptop at 2880x1418 ran the web build at 29 FPS.
	var limited := OS.has_feature("mobile") or OS.has_feature("web")
	_base_scale = render_scale(window.x * window.y, limited, low)
	get_viewport().scaling_3d_scale = _base_scale
	Engine.max_fps = 30 if low else 60
	if world:
		touch.visible = _touch_enabled()
		hud.set_touch(touch.visible)
		_frame_for_screen()


## 3D resolution scale. Phone GPU time grows with pixel count (Galaxy A23, 2408x1080: ~50 ms a
## frame at full size, ~25 ms at 0.6), so phones render the 3D view at about 0.8 million pixels
## (the close phone camera fills more of the screen with lit walls, so 1 million missed 30 FPS).
## Menus, HUD and text stay at full resolution. Low goes 25% further.
static func render_scale(screen_pixels: int, mobile: bool, low: bool) -> float:
	var scale := 1.0
	if mobile and screen_pixels > 0:
		scale = clampf(sqrt(0.8e6 / screen_pixels), 0.5, 1.0)
	return maxf(scale * (0.75 if low else 1.0), 0.4)


## Once a second on phones: the median GPU time (one-off spikes, like a room loading, don't count) decides whether the 3D view drops a resolution step
## (busy rooms, three echoes, a hot throttled phone) or climbs back towards _base_scale.
func _adapt_resolution() -> void:
	_gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if _gpu_ms.size() < 30:
		return
	_gpu_ms.sort()
	var viewport := get_viewport()
	viewport.scaling_3d_scale = adaptive_scale(viewport.scaling_3d_scale, _base_scale, _gpu_ms[_gpu_ms.size() / 2])
	_gpu_ms.clear()


## 30 FPS needs the GPU under 33 ms a frame. Above 30 ms: one step down (0.81x the pixels), never
## below 70% of the base. Under 21 ms: one step back up. The gap stops it flipping every second.
static func adaptive_scale(current: float, base: float, gpu_ms: float) -> float:
	if gpu_ms > 30.0:
		return maxf(current * 0.9, base * 0.7)
	if gpu_ms < 21.0:
		return minf(current / 0.9, base)
	return current


## With touch controls (a phone) the whole-room view leaves the character ~70 px tall on a 6"
## screen, so the fixed camera comes closer, tilts less and follows the player more.
func _frame_for_screen() -> void:
	camera.fixed_pitch_degrees = -60.0
	camera.frame_room(world.view_center, world.view_length)
	if _touch_enabled():
		camera.fixed_pitch_degrees = -50.0
		camera.fixed_follow = 0.75
		camera.fixed_distance = clampf(world.view_length * 0.6, 8.5, 12.0)
	else:
		camera.fixed_follow = 0.45
	camera.snap()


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
	_environment.ambient_light_color = Color(0.36, 0.44, 0.66)
	_environment.ambient_light_energy = 0.8
	# A cool gradient sky that is never seen, only reflected: gives metal something to shine with.
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.03, 0.06, 0.16)
	sky_material.sky_horizon_color = Color(0.2, 0.42, 0.75)
	sky_material.ground_horizon_color = Color(0.12, 0.22, 0.42)
	sky_material.ground_bottom_color = Color(0.01, 0.02, 0.05)
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	_environment.sky = sky
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.06, 0.1, 0.22)
	_environment.fog_density = 0.005
	_environment.fog_sky_affect = 0.0
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.9
	_environment.glow_bloom = 0.04
	_environment.glow_hdr_threshold = 0.9
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-55, 30, 0)
	_sun.light_energy = 0.8
	_sun.light_color = Color(0.82, 0.88, 1.0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	add_child(_sun)
