class_name Palette
extends RefCounted
## Game colours and shared materials.
## Navy = the world, electric blue = echoes, cyan = things you can use,
## violet = anomalies (memory shards), white = UI and you, orange = danger / recording.

const NAVY_DEEP := Color(0.02, 0.03, 0.08)
const FLOOR := Color(0.07, 0.1, 0.2)
const WALL := Color(0.11, 0.15, 0.28)
const DOOR := Color(0.13, 0.22, 0.38)
const CYAN := Color(0.1, 0.85, 0.95)
const ECHO_BLUE := Color(0.25, 0.55, 1.0)
const VIOLET := Color(0.65, 0.35, 1.0)
const DANGER := Color(1.0, 0.45, 0.1)
const WHITE := Color(0.93, 0.96, 1.0)
const DIM := Color(0.25, 0.32, 0.45)

static var _cache := {}


## Shared material per colour, so boxes of one colour batch together.
static func mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), glow]
	if not _cache.has(key):
		_cache[key] = unique(color, glow)
	return _cache[key]


## A material of its own, for objects that change colour at runtime.
static func unique(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## Switch an object's glow on/off (plates, lever handles, door lights).
## Off still glows faintly in the same colour, so usable things are always visible.
static func set_lit(m: StandardMaterial3D, lit: bool, color: Color = CYAN) -> void:
	var off := color.darkened(0.65)
	m.albedo_color = color if lit else off
	m.emission_enabled = true
	m.emission = color if lit else off
	m.emission_energy_multiplier = 2.5 if lit else 0.6


static func box_mesh(size: Vector3, material: Material, offset := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = offset
	mesh.material_override = material
	return mesh


static func box_shape(size: Vector3, offset := Vector3.ZERO) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = offset
	return shape


## Move a moving body instantly (on rewind). With sync_to_physics on, a plain position change
## would instead be applied as motion during the next physics step.
static func teleport(body: AnimatableBody3D, position: Vector3) -> void:
	body.sync_to_physics = false
	body.position = position
	body.sync_to_physics = true
