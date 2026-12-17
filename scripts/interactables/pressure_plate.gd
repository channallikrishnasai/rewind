class_name PressurePlate
extends TemporalInteractable
## Active while the player or any echo stands on it.
## Reset rule: none needed; it is recomputed from who is standing on it every tick.
## Uses a plain position check instead of physics overlap signals, which arrive a frame
## late and in no guaranteed order; this keeps replays exact.

@export var size := Vector2(1.6, 1.6)

var pressed := false
var _color := Palette.CYAN  ## cyan = held by you, echo blue = held by an echo
var _top: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Palette.WALL
	frame.metallic = 0.8
	frame.roughness = 0.3
	add_child(Palette.box_mesh(Vector3(size.x + 0.3, 0.04, size.y + 0.3), frame, Vector3(0, 0.02, 0)))
	_material = Palette.unique(Palette.DIM)
	_top = Palette.box_mesh(Vector3(size.x, 0.05, size.y), _material, Vector3(0, 0.05, 0))
	add_child(_top)
	_show(false)


func reset_state() -> void:
	pressed = false
	_show(false)


func temporal_tick(world: TemporalWorld, _tick: int) -> void:
	var now := false
	var by_player := false
	var positions := world.actor_positions()  # echoes first, the live player last
	for i in positions.size():
		var local := positions[i] - global_position
		if absf(local.x) <= size.x * 0.5 + 0.2 and absf(local.z) <= size.y * 0.5 + 0.2 \
				and local.y > -0.3 and local.y < 0.6:
			now = true
			by_player = by_player or i == positions.size() - 1
	var color := Palette.CYAN if by_player else Palette.ECHO_BLUE
	if now != pressed or (now and color != _color):
		var was := pressed
		pressed = now
		_color = color
		_show(pressed)
		if pressed != was:
			Sfx.play(&"plate_on" if pressed else &"plate_off")
		if pressed and not was:
			add_child(Effects.burst(color, 18, 0.6, Vector3(0, 0.1, 0), size.x * 0.4))
			add_child(Effects.ring(color, size.x * 1.6, 0.5, Vector3(0, 0.08, 0)))


func is_active() -> bool:
	return pressed


func _show(on: bool) -> void:
	Palette.set_lit(_material, on, _color if on else Palette.CYAN)
	_top.position.y = 0.03 if on else 0.05
