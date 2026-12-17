class_name Effects
extends RefCounted
## Cheap particle effects (CPU particles: work on every renderer, tiny counts for phones).

static var _materials := {}


## Glowing additive billboard dots of one colour.
static func spark_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = color
		m.albedo_texture = _dot_texture()
		_materials[key] = m
	return _materials[key]


static func _dot_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


static func _base(color: Color, amount: int, lifetime: float, dot_size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * dot_size
	quad.material = spark_material(color)
	p.mesh = quad
	p.amount = amount
	p.lifetime = lifetime
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	return p


## One-shot burst of sparks flying up and out; frees itself when done.
static func burst(color: Color, amount: int, lifetime: float, offset := Vector3.ZERO, spread := 0.5) -> CPUParticles3D:
	var p := _base(color, amount, lifetime, 0.09)
	p.position = offset
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -1.5, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## A flat ring on the ground that expands and fades (energy pulse). Frees itself.
static func ring(color: Color, end_scale: float, seconds: float, offset := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.42
	mesh.outer_radius = 0.5
	mesh.rings = 32
	mesh.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = offset
	node.scale = Vector3(0.3, 0.15, 0.3)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.tree_entered.connect(func() -> void:
		var tween := node.create_tween().set_parallel()
		tween.tween_property(node, "scale", Vector3(end_scale, 0.15, end_scale), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(material, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(node.queue_free), CONNECT_ONE_SHOT)
	return node


## Slow floating motes filling a box (room atmosphere, exit beam).
static func motes(color: Color, amount: int, extents: Vector3, rise := 0.15, dot_size := 0.05) -> CPUParticles3D:
	var p := _base(color, amount, 7.0, dot_size)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = rise * 0.5
	p.initial_velocity_max = rise
	p.gravity = Vector3.ZERO
	p.preprocess = 7.0  # already full when the room appears
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	return p
