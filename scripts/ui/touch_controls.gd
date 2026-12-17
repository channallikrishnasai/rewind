class_name TouchControls
extends CanvasLayer
## On-screen controls for phones: a floating joystick on the left, action buttons on the right.
## Buttons are TouchScreenButtons, so several can be held at once (move + jump).
## Swiping the free right half of the screen turns the Orbit camera (handled in GameCamera).

# action, label, radius, colour
const BUTTONS := [
	["jump", "JUMP", 62.0, Palette.WHITE],
	["interact", "USE", 48.0, Palette.CYAN],
	["rewind", "REWIND", 76.0, Palette.ECHO_BLUE],
	["record", "REC", 54.0, Palette.DANGER],
	["reset_room", "CLEAR", 44.0, Palette.DIM],
]
const MARGIN := 28.0

var _buttons := {}
var _joystick: TouchJoystick


func _ready() -> void:
	_joystick = TouchJoystick.new()
	add_child(_joystick)
	var normal := _circle(0.18)
	var pressed := _circle(0.5)
	for spec: Array in BUTTONS:
		var b := TouchScreenButton.new()
		b.action = spec[0]
		b.texture_normal = normal
		b.texture_pressed = pressed
		var shape := CircleShape2D.new()
		shape.radius = 64
		b.shape = shape
		b.shape_centered = true
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		b.scale = Vector2.ONE * spec[2] / 64.0
		b.modulate = spec[3]
		var text := UIKit.label(spec[1], 30 if spec[2] > 50 else 36)
		text.size = Vector2(128, 128)
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(text)
		add_child(b)
		_buttons[spec[0]] = b
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(_joystick.release)
	_layout()


func _layout() -> void:
	var safe := UIKit.safe_insets(get_viewport())
	var s := get_viewport().get_visible_rect().size - safe.size  # right/bottom edges clear of notches
	_joystick.rest_center = Vector2(170 + safe.position.x, s.y - 170)
	var jump := Vector2(s.x - MARGIN - 62, s.y - MARGIN - 62)
	var rewind := Vector2(s.x - MARGIN - 76, jump.y - 178)
	_place("jump", jump)
	_place("interact", Vector2(jump.x - 150, s.y - MARGIN - 48))
	_place("rewind", rewind)
	_place("record", Vector2(rewind.x - 170, rewind.y + 40))
	_place("reset_room", Vector2(s.x - MARGIN - 44, rewind.y - 138))


## True if a touch at this point lands on (or right next to) an action button.
func hits_button(point: Vector2) -> bool:
	if not visible:
		return false
	for b: TouchScreenButton in _buttons.values():
		var radius := 64.0 * b.scale.x
		if point.distance_to(b.position + Vector2.ONE * radius) <= radius * 1.2:
			return true
	return false


func _place(action: String, center: Vector2) -> void:
	var b: TouchScreenButton = _buttons[action]
	b.position = center - Vector2.ONE * 64.0 * b.scale.x


## A ring-edged disc drawn from a gradient, so no image files are needed.
static func _circle(fill_alpha: float) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.86, 0.9, 0.97, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, fill_alpha), Color(1, 1, 1, fill_alpha),
		Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
