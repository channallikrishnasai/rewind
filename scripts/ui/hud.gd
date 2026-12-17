class_name Hud
extends CanvasLayer
## In-game overlay: room name, echo slots, recording timer and frame, hint, messages,
## interact prompt, rewind flash, FPS, pause button.

signal pause_pressed

var world: TemporalWorld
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


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.theme()
	add_child(root)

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
	top_left.add_child(echo_row)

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


func show_room(new_world: TemporalWorld, info: Dictionary, touch: bool) -> void:
	world = new_world
	_title.text = info.title
	_hint.text = info.hint
	_keys.visible = not touch
	_shown_echoes = -1
	set_recording(false)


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


func flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color.a = 0.35
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.35)


func _process(_delta: float) -> void:
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if not is_instance_valid(world):
		return
	var count := world.echo_manager.count()
	if count != _shown_echoes:
		_shown_echoes = count
		for dot in _echo_dots.get_children():
			dot.queue_free()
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
