class_name TouchJoystick
extends Control
## Floating joystick: touch anywhere on the lower-left of the screen and drag.
## Feeds the normal move_* actions (with analogue strength), so the player code doesn't
## know whether input came from keys, a gamepad or the screen.

const RADIUS := 100.0

## Where the idle stick is drawn (set by TouchControls to stay clear of notches).
var rest_center := Vector2(170, 550)
var _finger := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var screen := get_viewport_rect().size
		if touch.pressed and _finger == -1 and touch.position.x < screen.x * 0.4 and touch.position.y > screen.y * 0.25:
			_finger = touch.index
			_origin = touch.position
			_knob = _origin
			queue_redraw()
		elif not touch.pressed and touch.index == _finger:
			release()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger:
		var offset := ((event as InputEventScreenDrag).position - _origin).limit_length(RADIUS)
		_knob = _origin + offset
		_apply(offset / RADIUS)
		queue_redraw()


func release() -> void:
	_finger = -1
	_apply(Vector2.ZERO)
	queue_redraw()


func _apply(v: Vector2) -> void:
	_press("move_right", v.x)
	_press("move_left", -v.x)
	_press("move_back", v.y)
	_press("move_forward", -v.y)


func _press(action: StringName, strength: float) -> void:
	if strength > 0.1:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _draw() -> void:
	var center := _origin if _finger != -1 else rest_center
	var knob := _knob if _finger != -1 else center
	var alpha := 1.0 if _finger != -1 else 0.4
	draw_circle(center, RADIUS, Color(1, 1, 1, 0.06 * alpha))
	draw_arc(center, RADIUS, 0, TAU, 48, Color(Palette.CYAN, 0.5 * alpha), 3.0)
	draw_circle(knob, 40, Color(Palette.CYAN, 0.45 * alpha))
