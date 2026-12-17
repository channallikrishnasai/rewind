class_name PressurePlate
extends TemporalInteractable
## Active while the player or any echo stands on it.
## Reset rule: none needed; it is recomputed from who is standing on it every tick.
## Uses a plain position check instead of physics overlap signals, which arrive a frame
## late and in no guaranteed order; this keeps replays exact.

@export var size := Vector2(1.6, 1.6)

var pressed := false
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
	for feet in world.actor_positions():
		var local := feet - global_position
		if absf(local.x) <= size.x * 0.5 + 0.2 and absf(local.z) <= size.y * 0.5 + 0.2 \
				and local.y > -0.3 and local.y < 0.6:
			now = true
			break
	if now != pressed:
		pressed = now
		_show(pressed)
		Sfx.play(&"plate_on" if pressed else &"plate_off")
		if pressed:
			add_child(Effects.burst(Palette.CYAN, 18, 0.6, Vector3(0, 0.1, 0), size.x * 0.4))


func is_active() -> bool:
	return pressed


func _show(on: bool) -> void:
	Palette.set_lit(_material, on)
	_top.position.y = 0.03 if on else 0.05
