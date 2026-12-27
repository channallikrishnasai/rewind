class_name RoomBuilder
extends RefCounted
## Builds a room (a TemporalWorld plus its contents) from short calls, so each room is
## a few readable lines instead of hundreds of lines of scene file.
## Coordinates: floor top is y = 0. The start is at +Z (near the camera), the exit towards -Z.

const FLOOR_SHADER := preload("res://assets/shaders/grid.gdshader")
const WALL_SHADER := preload("res://assets/shaders/facility.gdshader")
const WALL_HEIGHT := 3.0
## Inner walls and doors: too high to jump over (jump peaks at ~1.5 m), low enough not to hide
## what is behind them from the fixed camera.
const INNER_HEIGHT := 2.2
const DOOR_WIDTH := 2.5
## Physics layer 2: invisible walls that stop the player but not the orbit camera.
const INVISIBLE_LAYER := 2

var world := TemporalWorld.new()
var _half_width := 0.0
var _z_front := 0.0
var _z_back := 0.0
static var _floor_material: ShaderMaterial
static var _wall_material: ShaderMaterial


func _init() -> void:
	world.name = "Room"


func floor_material() -> ShaderMaterial:
	return shared_floor_material()


## One floor material for every room (so effects can pulse the grid).
static func shared_floor_material() -> ShaderMaterial:
	if _floor_material == null:
		_floor_material = _surface(FLOOR_SHADER)
	return _floor_material


func wall_material() -> ShaderMaterial:
	if _wall_material == null:
		_wall_material = _surface(WALL_SHADER)
	return _wall_material


static func _surface(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	if not Scenery.is_phone():
		material.shader = Scenery.rich_shader(shader)
		material.set_shader_parameter("detail", Scenery.noise_texture(false))
		material.set_shader_parameter("detail_normal", Scenery.noise_texture(true))
	return material


## A solid box. Pass material = null for an invisible one.
func box(center: Vector3, size: Vector3, material: Material, solid := true) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.position = center
	if material:
		node.add_child(Palette.box_mesh(size, material))
	if solid:
		node.add_child(Palette.box_shape(size))
	world.add_child(node)
	return node


func _rect(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, material: Material, solid := true) -> Node3D:
	var center := Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	var size := Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return box(center, size, material, solid)


## Walkable floor whose top is at `top`.
func floor_rect(x0: float, x1: float, z0: float, z1: float, top := 0.0) -> void:
	_rect(x0, x1, z0, z1, top - 1.0, top, floor_material())


## A raised block you can stand on (top at `top`, standing on the ground).
func ledge(x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	_rect(x0, x1, z0, z1, 0.0, top, floor_material())


func wall(x0: float, x1: float, z0: float, z1: float, height := WALL_HEIGHT) -> void:
	_rect(x0, x1, z0, z1, 0.0, height, wall_material())


## Floor plus side and back walls. The camera side gets an invisible wall and a low curb,
## so the view is never blocked.
func shell(half_width: float, z_front: float, z_back: float, with_floor := true) -> void:
	world.view_center = Vector3(0, 0, (z_front + z_back) / 2)
	world.view_length = maxf(z_front - z_back, half_width * 2)
	if with_floor:
		floor_rect(-half_width, half_width, z_front, z_back)
	var x := half_width
	wall(-x - 0.5, -x, z_front + 0.5, z_back - 0.5)
	wall(x, x + 0.5, z_front + 0.5, z_back - 0.5)
	wall(-x - 0.5, x + 0.5, z_back, z_back - 0.5)
	_half_width = half_width
	_z_front = z_front
	_z_back = z_back
	_rect(-x, x, z_front, z_front + 0.5, 0.0, 0.25, wall_material(), false)
	_architecture(half_width, z_front, z_back)
	# Drifting dust in the air: depth and atmosphere for a few dozen sprites.
	var dust_area := Vector3(x, 1.4, (z_front - z_back) / 2)
	var dust_color := Palette.CYAN.lightened(0.3)
	var dust: Node3D = Scenery.dust(dust_color, dust_area) if Scenery.enabled() else Effects.motes(dust_color, 36, dust_area, 0.12, 0.04)
	dust.position = Vector3(0, 1.5, (z_front + z_back) / 2)
	world.add_child(dust)
	if Scenery.enabled():
		Scenery.add_to_room(world, half_width, z_front, z_back)
	var invisible := _rect(-x, x, z_front, z_front + 0.5, 0.0, 6.0, null) as StaticBody3D
	invisible.collision_layer = 1 << (INVISIBLE_LAYER - 1)


## Visual-only facility detail around the playable box: pillars with light strips, vents and
## conduits on the side walls, a raised back wall with machinery, a deep lower level seen
## through pits and past the walls, and distant reactor towers in the fog.
## Nothing here has collision, so puzzles and movement are unchanged.
func _architecture(half_width: float, z_front: float, z_back: float) -> void:
	var detail := Node3D.new()
	detail.name = "Architecture"
	world.add_child(detail)
	var metal := _metal(Palette.WALL.darkened(0.25), 0.8, 0.35)
	var dark := _metal(Palette.NAVY_DEEP.lightened(0.05), 0.6, 0.5)
	var strip := Palette.mat(Palette.ECHO_BLUE, 1.6)
	var amber := Palette.mat(Color(1.0, 0.62, 0.25), 1.2)
	var length := z_front - z_back
	var count := int(length / 4.0)
	for side in [-1.0, 1.0]:
		var x: float = side * (half_width + 0.06)
		for i in count + 1:
			var z := z_front - 0.5 - i * (length - 1.0) / maxf(count, 1)
			detail.add_child(Palette.box_mesh(Vector3(0.22, 3.6, 0.5), metal, Vector3(x, 1.8, z)))  # pillar
			if i % 2 == 0:
				detail.add_child(Palette.box_mesh(Vector3(0.03, 2.4, 0.08), strip, Vector3(x - side * 0.12, 1.5, z)))
			elif i < count:
				# Vent between pillars: a dark panel with slats.
				var vz := z - (length - 1.0) / maxf(count, 1) * 0.5
				detail.add_child(Palette.box_mesh(Vector3(0.04, 0.6, 1.2), dark, Vector3(x - side * 0.02, 2.0, vz)))
				for slat in 4:
					detail.add_child(Palette.box_mesh(Vector3(0.05, 0.04, 1.1), metal, Vector3(x - side * 0.04, 1.8 + slat * 0.13, vz)))
		# Conduit along the wall top, with small amber status lights.
		var pipe := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.09
		cylinder.bottom_radius = 0.09
		cylinder.height = length + 1.0
		cylinder.radial_segments = Scenery.segments(8)
		pipe.mesh = cylinder
		pipe.material_override = metal
		pipe.rotation.x = PI / 2
		pipe.position = Vector3(side * (half_width + 0.25), 3.12, (z_front + z_back) / 2)
		detail.add_child(pipe)
		for i in int(length / 6.0):
			detail.add_child(Palette.box_mesh(Vector3(0.1, 0.06, 0.1), amber, Vector3(side * (half_width + 0.25), 3.24, z_front - 3.0 - i * 6.0)))
	# Back wall rises into a machinery bank above the playable wall.
	detail.add_child(Palette.box_mesh(Vector3(half_width * 2 + 1.0, 3.0, 0.8), metal, Vector3(0, 4.5, z_back - 0.6)))
	for i in 5:
		var bx := -half_width + 0.8 + i * (half_width * 2 - 1.6) / 4.0
		detail.add_child(Palette.box_mesh(Vector3(0.9, 1.6, 0.3), dark, Vector3(bx, 4.4, z_back - 0.15)))
		detail.add_child(Palette.box_mesh(Vector3(0.7, 0.04, 0.05), strip if i % 2 == 0 else amber, Vector3(bx, 4.1 + (i % 3) * 0.25, z_back + 0.01)))
	var sign_label := Label3D.new()
	sign_label.text = "AETERNUM  //  TEMPORAL RESEARCH"
	sign_label.font_size = 64
	sign_label.pixel_size = 0.006
	sign_label.modulate = Color(Palette.CYAN, 0.75)
	sign_label.outline_size = 0
	sign_label.shaded = false
	sign_label.position = Vector3(0, 5.6, z_back - 0.18)
	detail.add_child(sign_label)
	# Deep lower level: visible through pits and past the walls, gives the room real depth.
	detail.add_child(Palette.box_mesh(Vector3(90, 0.5, 90), wall_material(), Vector3(0, -9.0, (z_front + z_back) / 2)))
	# Reactor towers out in the fog.
	var tower_metal := _metal(Palette.WALL.darkened(0.4), 0.7, 0.4)
	var spots := [Vector2(-1, 0.2), Vector2(1, -0.3), Vector2(-1, -0.9), Vector2(1, 0.8), Vector2(0.3, -1.6), Vector2(-0.4, -1.7)]
	for i in spots.size():
		var spot: Vector2 = spots[i]
		var tower := MeshInstance3D.new()
		var column := CylinderMesh.new()
		column.top_radius = 1.0 + (i % 3) * 0.5
		column.bottom_radius = column.top_radius * 1.15
		column.height = 8.0 + (i % 2) * 3.0  # tops stay near floor level: depth without blocking the view
		column.radial_segments = Scenery.segments(12)
		tower.mesh = column
		tower.material_override = tower_metal
		var tx := spot.x * (half_width + 7.0 + (i % 2) * 4.0)
		var tz := (z_front + z_back) / 2 + spot.y * length * 0.6
		tower.position = Vector3(tx, -9.0 + column.height / 2, tz)
		detail.add_child(tower)
		for band in 3:
			var ring := MeshInstance3D.new()
			var band_mesh := CylinderMesh.new()
			band_mesh.top_radius = column.top_radius * 1.04
			band_mesh.bottom_radius = column.top_radius * 1.04
			band_mesh.height = 0.12
			band_mesh.radial_segments = Scenery.segments(12)
			ring.mesh = band_mesh
			ring.material_override = Palette.mat(Palette.ECHO_BLUE if (i + band) % 3 else Palette.VIOLET, 1.4)
			ring.position = Vector3(tx, -7.5 + band * 2.6 + (i % 2), tz)
			detail.add_child(ring)


static var _metals := {}


static func _metal(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), metallic, roughness]
	if not _metals.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.roughness = roughness
		_metals[key] = m
	return _metals[key]


## A wall across the room at z with a doorway centred on door_x.
func divider(z: float, half_width: float, door_x: float, door_width := DOOR_WIDTH) -> void:
	var left := door_x - door_width / 2
	var right := door_x + door_width / 2
	if left > -half_width:
		wall(-half_width, left, z - 0.2, z + 0.2, INNER_HEIGHT)
	if right < half_width:
		wall(right, half_width, z - 0.2, z + 0.2, INNER_HEIGHT)


## Orange warning strips on both edges of a pit that runs across the room.
func pit_edges(half_width: float, z_near: float, z_far: float) -> void:
	var danger := Palette.mat(Palette.DANGER, 1.5)
	_rect(-half_width, half_width, z_near, z_near - 0.25, 0.0, 0.02, danger, false)
	_rect(-half_width, half_width, z_far, z_far + 0.25, 0.0, 0.02, danger, false)


func spawn(x: float, z: float, y := 0.0) -> void:
	world.spawn_position = Vector3(x, y + 0.05, z)


func exit(x: float, z: float, y := 0.0) -> void:
	var zone := ExitZone.new()
	zone.position = Vector3(x, y, z)
	world.add_child(zone)


func plate(id: StringName, x: float, z: float, y := 0.0) -> PressurePlate:
	var p := PressurePlate.new()
	p.temporal_id = id
	p.position = Vector3(x, y, z)
	world.add_child(p)
	return p


func lever(id: StringName, x: float, z: float, timed_seconds := 0.0, y := 0.0) -> Lever:
	var l := Lever.new()
	l.temporal_id = id
	l.timed_seconds = timed_seconds
	l.position = Vector3(x, y, z)
	world.add_child(l)
	return l


## A door filling a divider's doorway; sinks into the floor when powered.
func door(id: StringName, x: float, z: float, sources: Array[StringName], require_all := true) -> Door:
	var d := Door.new()
	d.temporal_id = id
	d.sources = sources
	d.require_all = require_all
	d.size = Vector3(DOOR_WIDTH, INNER_HEIGHT, 0.4)
	d.open_offset = Vector3(0, -INNER_HEIGHT - 0.05, 0)
	d.position = Vector3(x, 0.0, z)
	world.add_child(d)
	return d


## A bridge over a pit; hidden below the floor until powered, then rises to y = 0.
func bridge(id: StringName, x0: float, x1: float, z0: float, z1: float, sources: Array[StringName]) -> Door:
	const DROP := 2.6
	const THICKNESS := 0.3
	var d := Door.new()
	d.temporal_id = id
	d.sources = sources
	d.size = Vector3(absf(x1 - x0), THICKNESS, absf(z1 - z0))
	d.position = Vector3((x0 + x1) / 2, -THICKNESS - DROP, (z0 + z1) / 2)
	d.open_offset = Vector3(0, DROP, 0)
	d.move_seconds = 0.6
	d.show_lights = false
	d.color = Palette.CYAN.darkened(0.55)
	d.glow = 0.6
	world.add_child(d)
	return d


## A platform whose top starts at (x, y, z) and moves by `travel`.
## A lift that rises is a solid column down to the floor, so nobody can walk under it and be crushed.
func platform(id: StringName, x: float, z: float, size: Vector2, travel: Vector3, period_seconds: float, y := 0.02) -> MovingPlatform:
	var p := MovingPlatform.new()
	p.temporal_id = id
	p.size = Vector3(size.x, 0.3 + maxf(travel.y, 0.0), size.y)
	p.travel = travel
	p.period_seconds = period_seconds
	p.position = Vector3(x, y, z)
	world.add_child(p)
	return p


func shard(id: StringName, x: float, y: float, z: float) -> MemoryShard:
	var s := MemoryShard.new()
	s.temporal_id = id
	s.position = Vector3(x, y, z)
	world.add_child(s)
	return s
