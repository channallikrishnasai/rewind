class_name Scenery
extends RefCounted
## Extra visuals for PCs and desktop browsers on High quality. Phones keep the plain look, whose
## frame rate was measured on a real one. Looks only: no collision, and no global random numbers.

static var _noise_textures := {}
static var _rich_shaders := {}


static func enabled() -> bool:
	return not is_phone() and Settings.get_value("quality", "high") != "low"


static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Round meshes get twice the sides here.
static func segments(count: int) -> int:
	return count * 2 if not is_phone() else count


## The same shader, with its RICH part (surface texture and gloss) compiled in.
static func rich_shader(plain: Shader) -> Shader:
	if not _rich_shaders.has(plain):  # one compile per game, not one per room
		var shader := Shader.new()
		shader.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define RICH")
		_rich_shaders[plain] = shader
	return _rich_shaders[plain]


static func noise_texture(normal_map: bool) -> NoiseTexture2D:
	if not _noise_textures.has(normal_map):
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.02
		noise.fractal_octaves = 5
		var texture := NoiseTexture2D.new()
		texture.width = 256
		texture.height = 256
		texture.seamless = true
		texture.generate_mipmaps = true
		texture.as_normal_map = normal_map
		texture.bump_strength = 6.0
		texture.noise = noise
		_noise_textures[normal_map] = texture
	return _noise_textures[normal_map]


## Everything around a room. Call once its floor, walls and architecture are in place.
static func add_to_room(world: Node3D, half_width: float, z_front: float, z_back: float) -> void:
	var middle := (z_front + z_back) / 2
	var length := z_front - z_back
	# Reflections of the room itself on its floor and metal, captured once. Only what exists now
	# (layer 2) is captured, so no player, echo or door is frozen into them.
	for mesh: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
	var probe := ReflectionProbe.new()
	probe.cull_mask = 2
	probe.size = Vector3(half_width * 2 + 1.0, 8.0, length + 1.0)
	probe.position = Vector3(0, 3.0, middle)
	probe.origin_offset = Vector3(0, -1.4, 0)
	probe.box_projection = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	world.add_child(probe)
	_city(world, half_width, middle, length)
	_vapor(world, middle)
	for side: float in [-1.0, 1.0]:
		for i in maxi(int(length / 7.0), 1):
			_god_ray(world, Vector3(side * (half_width - 0.9), 2.6, z_front - 3.5 - i * 7.0), side)


## Dust simulated on the GPU, swirled by turbulence: like Effects.motes, but four times as many.
## Browsers get CPU dust: Chrome on Windows froze for a minute compiling the GPU simulation.
static func dust(color: Color, extents: Vector3) -> Node3D:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return Effects.motes(color, 90, extents, 0.12, 0.035)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.035
	quad.material = Effects.spark_material(color)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = extents
	motion.direction = Vector3.UP
	motion.spread = 40.0
	motion.initial_velocity_min = 0.06
	motion.initial_velocity_max = 0.12
	motion.gravity = Vector3.ZERO
	motion.color_ramp = ramp
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.3
	motion.turbulence_influence_min = 0.02
	motion.turbulence_influence_max = 0.06
	var particles := GPUParticles3D.new()
	particles.amount = 150
	particles.lifetime = 7.0
	particles.preprocess = 7.0  # already full when the room appears
	particles.process_material = motion
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(-extents - Vector3.ONE, extents * 2 + Vector3.ONE * 2)
	return particles


## One draw call: a skyline of facility blocks out in the fog. Low in front of the room, where
## the camera is.
static func _city(world: Node3D, half_width: float, middle: float, length: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2149
	var blocks: Array[Transform3D] = []
	var clear := Vector2(half_width + 12.0, length / 2 + 10.0)  # keeps off the room and its towers
	for i in 320:
		var at := Vector2(random.randf_range(-60, 60), random.randf_range(-65, 45))
		var size := Vector3(random.randf_range(2, 5), random.randf_range(7, 13), random.randf_range(2, 5))
		if absf(at.x) < clear.x and absf(at.y) < clear.y:
			continue
		if at.y < -clear.y:
			size.y += random.randf_range(0, 14)
		blocks.append(Transform3D(Basis.from_scale(size), Vector3(at.x, -9.0 + size.y / 2, middle + at.y)))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = blocks.size()
	for i in blocks.size():
		multimesh.set_instance_transform(i, blocks[i])
	var city := MultiMeshInstance3D.new()
	city.name = "City"
	city.multimesh = multimesh
	city.material_override = _material(preload("res://assets/shaders/city.gdshader"))
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(city)


static func _vapor(world: Node3D, middle: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	var material := _material(preload("res://assets/shaders/vapor.gdshader"))
	material.set_shader_parameter("noise", noise_texture(false))
	_add(world, plane, material, Vector3(0, -4.5, middle))


static func _god_ray(world: Node3D, at: Vector3, side: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.25
	cone.bottom_radius = 1.1
	cone.height = 5.4
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 24
	var shaft := _add(world, cone, _material(preload("res://assets/shaders/god_ray.gdshader")), at)
	shaft.rotation.z = side * 0.16


## The wide horizontal streak an anamorphic lens gives a bright light.
static func lens_streak(parent: Node3D, color: Color, width: float, at: Vector3) -> void:
	if not enabled():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 0.3)
	_add(parent, quad, Effects.spark_material(color), at)


static func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
