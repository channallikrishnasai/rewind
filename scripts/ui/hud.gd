class_name Hud
extends CanvasLayer
## In-game overlay: room name, echo slots, recording timer and frame, hint, messages,
## interact prompt, rewind flash, FPS, pause button.

signal pause_pressed

const REWIND_SHADER := preload("res://assets/shaders/rewind.gdshader")
## How each room hint names the controls, for keyboard and for touch.
const KEY_NAMES := {"move": "WASD", "jump": "Space", "record": "R", "rewind": "Q", "use": "E", "clear": "Backspace"}
const TOUCH_NAMES := {"move": "the left side of the screen", "jump": "JUMP", "record": "REC", "rewind": "REWIND", "use": "USE", "clear": "CLEAR"}

var world: TemporalWorld
var _root: Control
var _info := {}
var _rewind_fx: ColorRect
var _rewind_tween: Tween
var _intro: VBoxContainer
var _intro_tween: Tween
var _title: Label
var _hint: Label
var _echo_dots: HBoxContainer
var _rec_box: VBoxContainer
var _rec_label: Label
var _rec_bar: ProgressBar
var _rec_frame: Panel
var _toast: Label
var _prompt: Label
var _flash: ColorRect
var _fps: Label
var _keys: Label
var _toast_tween: Tween
var _flash_tween: Tween
var _shown_echoes := -1
var _echo_count: Label
var _objective: Label
var _bars: Array[ColorRect] = []
var _timecode: Label
var _bars_tween: Tween


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.theme()
	add_child(root)
	_root = root

	_rewind_fx = ColorRect.new()
	_rewind_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rewind_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fx_material := ShaderMaterial.new()
	fx_material.shader = REWIND_SHADER
	_rewind_fx.material = fx_material
	_rewind_fx.visible = false
	add_child(_rewind_fx)
	move_child(_rewind_fx, 0)  # under the HUD text, over the 3D view

	# Letterbox bars and a time code for the rewind cinematic.
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.0, 0.0, 0.02, 0.92)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = 0.0 if top else 1.0
		bar.visible = false
		add_child(bar)
		_bars.append(bar)
	_timecode = UIKit.label("", 30, Palette.VIOLET.lightened(0.35))
	_timecode.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_timecode.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_timecode.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_timecode.position.y -= 18
	_timecode.visible = false
	add_child(_timecode)

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(Palette.ECHO_BLUE, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)

	_rec_frame = Panel.new()
	_rec_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rec_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.draw_center = false
	frame_style.border_color = Palette.DANGER
	frame_style.set_border_width_all(6)
	_rec_frame.add_theme_stylebox_override("panel", frame_style)
	_rec_frame.visible = false
	root.add_child(_rec_frame)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(24, 16)
	root.add_child(top_left)
	_title = UIKit.label("", 22, Palette.CYAN)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top_left.add_child(_title)
	var echo_row := HBoxContainer.new()
	echo_row.add_theme_constant_override("separation", 8)
	var echo_label := UIKit.label("ECHOES", 16, Palette.ECHO_BLUE)
	echo_row.add_child(echo_label)
	_echo_dots = HBoxContainer.new()
	_echo_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	echo_row.add_child(_echo_dots)
	_echo_count = UIKit.label("0 / 3", 16, Palette.ECHO_BLUE)
	echo_row.add_child(_echo_count)
	top_left.add_child(echo_row)
	_objective = UIKit.label("OBJECTIVE  //  reach the exit beam", 14, Color(Palette.WHITE, 0.55))
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top_left.add_child(_objective)

	_rec_box = VBoxContainer.new()
	_rec_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_rec_box.offset_left = -140
	_rec_box.offset_right = 140
	_rec_box.offset_top = 14
	_rec_label = UIKit.label("REC", 22, Palette.DANGER)
	_rec_box.add_child(_rec_label)
	_rec_bar = ProgressBar.new()
	_rec_bar.show_percentage = false
	_rec_bar.max_value = 1.0
	_rec_bar.custom_minimum_size = Vector2(280, 10)
	_rec_box.add_child(_rec_bar)
	_rec_box.visible = false
	root.add_child(_rec_box)

	_hint = UIKit.label("", 18, Color(Palette.WHITE, 0.85))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.anchor_right = 1.0
	_hint.offset_left = 330
	_hint.offset_right = -330
	_hint.offset_top = -130
	_hint.offset_bottom = -44
	root.add_child(_hint)

	_toast = UIKit.label("", 26, Palette.WHITE)
	_toast.set_anchors_preset(Control.PRESET_CENTER)
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = -120
	_toast.modulate.a = 0.0
	root.add_child(_toast)

	_prompt = UIKit.label("", 22, Palette.CYAN)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.offset_top = -180
	root.add_child(_prompt)

	_fps = UIKit.label("", 14, Palette.DIM)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.offset_left = -200
	_fps.offset_right = -96
	_fps.offset_top = 26
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_fps)

	var pause := UIKit.button("II", func() -> void: pause_pressed.emit(), 64)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -84
	pause.offset_top = 14
	pause.offset_right = -20
	pause.focus_mode = Control.FOCUS_NONE
	root.add_child(pause)

	_keys = UIKit.label("R record    Q rewind    E use    Backspace clear echoes    C camera    Esc pause", 15, Palette.DIM)
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -34
	root.add_child(_keys)
	_intro = VBoxContainer.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.alignment = BoxContainer.ALIGNMENT_CENTER
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(UIKit.label("", 22, Palette.ECHO_BLUE))
	var big := UIKit.label("", 64, Palette.WHITE)
	big.add_theme_constant_override("outline_size", 8)
	big.add_theme_color_override("font_outline_color", Color(Palette.CYAN, 0.3))
	_intro.add_child(big)
	_intro.modulate.a = 0.0
	root.add_child(_intro)
	_fps.visible = OS.is_debug_build()
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()


## Keep HUD text and the pause button clear of notches and rounded corners.
func _fit_safe_area() -> void:
	var safe := UIKit.safe_insets(get_viewport())
	_root.offset_left = safe.position.x
	_root.offset_top = safe.position.y
	_root.offset_right = -safe.size.x
	_root.offset_bottom = -safe.size.y


func show_room(new_world: TemporalWorld, info: Dictionary, touch: bool) -> void:
	world = new_world
	_info = info
	_title.text = info.title
	set_touch(touch)
	_shown_echoes = -1
	set_recording(false)


## Big room title that fades in and out when a room starts.
func intro(number: int, title: String) -> void:
	(_intro.get_child(0) as Label).text = "ROOM %d" % number
	(_intro.get_child(1) as Label).text = title.to_upper()
	if _intro_tween:
		_intro_tween.kill()
	_intro.modulate.a = 0.0
	_intro_tween = create_tween()
	_intro_tween.tween_property(_intro, "modulate:a", 1.0, 0.35)
	_intro_tween.tween_interval(1.2)
	_intro_tween.tween_property(_intro, "modulate:a", 0.0, 0.6)


## Name keyboard keys or on-screen buttons in the hint and prompts.
func set_touch(touch: bool) -> void:
	_keys.visible = not touch
	if _info.has("hint"):
		_hint.text = String(_info.hint).format(TOUCH_NAMES if touch else KEY_NAMES)


func set_recording(recording: bool) -> void:
	_rec_box.visible = recording
	_rec_frame.visible = recording


func toast(text: String) -> void:
	_toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func flash(color := Palette.ECHO_BLUE, alpha := 0.35, seconds := 0.35) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color = Color(color, alpha)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, seconds)


## The signature rewind: the screen tears and washes blue for half a second, then settles.
## hold = seconds the distortion stays strong (the rewind cinematic) before it clears.
func rewind_effect(hold := 0.0) -> void:
	flash(Palette.WHITE, 0.25, 0.25)
	if _rewind_tween:
		_rewind_tween.kill()
	var fx := _rewind_fx.material as ShaderMaterial
	_rewind_fx.visible = true
	_rewind_tween = create_tween()
	if hold > 0.0:
		_rewind_tween.tween_method(func(v: float) -> void: fx.set_shader_parameter("amount", v), 1.0, 0.55, hold)
	_rewind_tween.tween_method(func(v: float) -> void: fx.set_shader_parameter("amount", v), 0.55 if hold > 0.0 else 1.0, 0.0, 0.6) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_rewind_tween.tween_callback(func() -> void: _rewind_fx.visible = false)


## Cinematic framing: letterbox bars slide in (on) or out (off), with the time code.
func cinematic(on: bool) -> void:
	if _bars_tween:
		_bars_tween.kill()
	var height := get_viewport().get_visible_rect().size.y * 0.1
	_bars_tween = create_tween().set_parallel()
	for i in _bars.size():
		var bar := _bars[i]
		bar.visible = true
		var direction := -1.0 if i == 0 else 1.0
		# Top bar grows down from the top edge, bottom bar up from the bottom edge.
		var shown_top := 0.0 if i == 0 else -height
		var shown_bottom := height if i == 0 else 0.0
		if on:
			bar.offset_top = shown_top + direction * height
			bar.offset_bottom = shown_bottom + direction * height
		_bars_tween.tween_property(bar, "offset_top", shown_top if on else shown_top + direction * height, 0.25) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_bars_tween.tween_property(bar, "offset_bottom", shown_bottom if on else shown_bottom + direction * height, 0.25) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_timecode.visible = on
	_root.visible = not on  # the cinematic is clean: no HUD text over it
	if not on:
		_bars_tween.chain().tween_callback(func() -> void:
			for bar in _bars:
				bar.visible = false)


## Time code shown while the timeline plays backwards.
func set_timecode(seconds: float) -> void:
	_timecode.text = "<<  REWIND  %02d:%05.2f" % [int(seconds) / 60, fmod(seconds, 60.0)]


## A take starts: orange flash and the REC label pops in.
func record_start() -> void:
	flash(Palette.DANGER, 0.3, 0.4)
	_rec_label.pivot_offset = _rec_label.size / 2
	_rec_label.scale = Vector2.ONE * 1.6
	create_tween().tween_property(_rec_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if not is_instance_valid(world):
		return
	var count := world.echo_manager.count()
	if count != _shown_echoes:
		_shown_echoes = count
		for dot in _echo_dots.get_children():
			dot.queue_free()
		_echo_count.text = "%d / %d" % [count, world.max_echoes]
		for i in world.max_echoes:
			var dot := ColorRect.new()
			dot.custom_minimum_size = Vector2(16, 16)
			dot.color = Palette.ECHO_BLUE if i < count else Color(Palette.DIM, 0.5)
			_echo_dots.add_child(dot)
	if world.state == TemporalWorld.State.RECORDING:
		var progress := world.record_progress()
		_rec_bar.value = progress
		_rec_label.text = "REC  %.1f s" % (progress * TemporalWorld.MAX_RECORD_TICKS / TemporalWorld.TICKS_PER_SECOND)
		_rec_frame.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
	var lever := world.interact_target() if world.state != TemporalWorld.State.COMPLETE else null
	_prompt.text = ("Pull lever  [%s]" % ("USE" if not _keys.visible else "E")) if lever else ""
