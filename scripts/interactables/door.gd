class_name Door
extends TemporalInteractable
## A barrier powered by plates/levers (sources). When powered it slides by open_offset.
## Doors sink into the floor; bridges rise out of a pit. Same code, different numbers.
## Reset rule: closed. It has no memory of its own: every tick it moves toward what its
## sources say right now, so it always replays the same way.

@export var size := Vector3(2.5, 3.0, 0.4)
@export var sources: Array[StringName] = []
@export var require_all := true
@export var open_offset := Vector3(0, -3.05, 0)
@export var move_seconds := 0.35
@export var show_lights := true
@export var color := Palette.DOOR
@export var glow := 0.0

## 0 = closed, 1 = fully open.
var open_amount := 0.0
var _body: AnimatableBody3D
var _lights: Array[StandardMaterial3D] = []
var _powered := false
var _material: StandardMaterial3D
var _seam: StandardMaterial3D
var _status: StandardMaterial3D


func _ready() -> void:
	_body = AnimatableBody3D.new()
	add_child(_body)
	# A glowing door (a bridge) gets its own material so it can stay dim until it is up.
	if glow > 0.0:
		_material = Palette.unique(color, glow)
	else:
		_material = Palette.mat(color)
		_material.metallic = 0.7
		_material.roughness = 0.28
	_body.add_child(Palette.box_mesh(size, _material, Vector3(0, size.y / 2, 0)))
	if glow == 0.0:
		# Glowing seam down the middle and along the top: lights up when the door is powered.
		_seam = Palette.unique(Palette.DIM)
		for z in [size.z / 2 + 0.01, -size.z / 2 - 0.01]:
			_body.add_child(Palette.box_mesh(Vector3(0.05, size.y - 0.2, 0.02), _seam, Vector3(0, size.y / 2, z)))
			_body.add_child(Palette.box_mesh(Vector3(size.x - 0.2, 0.05, 0.02), _seam, Vector3(0, size.y - 0.12, z)))
		Palette.set_lit(_seam, false)
		# Frame posts either side (visual only; the divider wall does the blocking).
		var post := StandardMaterial3D.new()
		post.albedo_color = Palette.WALL.darkened(0.2)
		post.metallic = 0.8
		post.roughness = 0.3
		_status = Palette.unique(Palette.DANGER, 1.5)
		for side in [-1.0, 1.0]:
			var x: float = side * (size.x / 2 + 0.1)
			add_child(Palette.box_mesh(Vector3(0.22, size.y + 0.25, size.z + 0.3), post, Vector3(x, (size.y + 0.25) / 2, 0)))
			for z in [size.z / 2 + 0.16, -size.z / 2 - 0.16]:
				add_child(Palette.box_mesh(Vector3(0.06, size.y * 0.6, 0.02), _status, Vector3(x, size.y * 0.45, z)))
		add_child(Palette.box_mesh(Vector3(size.x + 0.42, 0.2, size.z + 0.3), post, Vector3(0, size.y + 0.15, 0)))  # lintel
	_body.add_child(Palette.box_shape(size, Vector3(0, size.y / 2, 0)))
	if show_lights:
		for i in sources.size():
			var light := Palette.unique(Palette.DIM)
			var x := (i - (sources.size() - 1) / 2.0) * 0.45
			_body.add_child(Palette.box_mesh(Vector3(0.28, 0.28, 0.06), light, Vector3(x, size.y - 0.45, size.z / 2 + 0.03)))
			_lights.append(light)
	reset_state()


func tick_priority() -> int:
	return 1


func reset_state() -> void:
	open_amount = 0.0
	_powered = false
	if _seam:
		Palette.set_lit(_seam, false)
		Palette.set_lit(_status, true, Palette.DANGER)
	for light in _lights:
		Palette.set_lit(light, false)
	if _body:
		Palette.teleport(_body, Vector3.ZERO)
	_apply()


func temporal_tick(world: TemporalWorld, _tick: int) -> void:
	var active := 0
	for i in sources.size():
		var source := world.get_interactable(sources[i])
		var on := source != null and source.is_active()
		if on:
			active += 1
		if i < _lights.size():
			Palette.set_lit(_lights[i], on)
	var powered := not sources.is_empty() and (active == sources.size() if require_all else active > 0)
	if powered != _powered:
		_powered = powered
		Sfx.play(&"door", 1.0 if powered else 0.8)
		if _seam:
			Palette.set_lit(_seam, powered)
			Palette.set_lit(_status, true, Palette.CYAN if powered else Palette.DANGER)
	var step := 1.0 / (move_seconds * TemporalWorld.TICKS_PER_SECOND)
	open_amount = move_toward(open_amount, 1.0 if powered else 0.0, step)
	_apply()


func is_active() -> bool:
	return open_amount >= 1.0


func _apply() -> void:
	if _body:
		_body.position = open_offset * smoothstep(0.0, 1.0, open_amount)  # ease in and out
	if glow > 0.0 and _material:
		_material.emission_energy_multiplier = glow * (0.1 + 0.9 * open_amount)
		_material.albedo_color = color.darkened(0.7 * (1.0 - open_amount))
