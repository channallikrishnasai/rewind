class_name EchoController
extends Node3D
## A holographic past self. Plays back one TimelineData: its position each tick comes from
## the recording (not from physics), so it can never drift. It has no collision: it can't
## block the player, but pressure plates still count it as standing on them.

const SHADER := preload("res://assets/shaders/hologram.gdshader")
const TICK := 1.0 / 60.0

var data: TimelineData
## Body and bright parts (visor, ring) share the effect settings; kept in step together.
var _materials: Array[ShaderMaterial] = []
var _model: CharacterModel
var _reveal := 1.0
var _last_position := Vector3.ZERO


func _ready() -> void:
	var body := _hologram(Palette.ECHO_BLUE, 1.0)
	var bright := _hologram(Palette.ECHO_BLUE.lightened(0.35), 2.2)
	_model = CharacterModel.build(body, body, bright)
	_model.scale = Vector3.ONE * 1.1
	add_child(_model)
	var light := OmniLight3D.new()
	light.light_color = Palette.ECHO_BLUE
	light.light_energy = 0.7
	light.omni_range = 2.2
	light.position.y = 1.1
	add_child(light)
	_build_trail()


## Faint dots on the floor along the echo's whole path, brighter where it pulls a lever,
## so you can plan around what your past selves will do.
func _build_trail() -> void:
	if data == null or data.frame_count() < 2:
		return
	var marks: Array[Vector3] = []
	var colors: Array[Color] = []
	var last := Vector3.INF
	for t in data.frame_count():
		var p := data.position_at(t)
		if p.distance_to(last) >= 0.45:
			marks.append(p)
			colors.append(Color(Palette.ECHO_BLUE.lightened(0.2), 0.9))
			last = p
	for event in data.events:
		marks.append(data.position_at(event.tick))
		colors.append(Color(Palette.CYAN, 1.0))
	var dot := QuadMesh.new()
	dot.size = Vector2(0.24, 0.24)
	dot.orientation = PlaneMesh.FACE_Y
	var material := Effects.spark_material(Color.WHITE).duplicate() as StandardMaterial3D
	material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	dot.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = dot
	multimesh.instance_count = marks.size()
	for i in marks.size():
		var size := 2.2 if colors[i].a >= 1.0 else 1.0
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), marks[i] + Vector3.UP * 0.07))
		multimesh.set_instance_color(i, colors[i])
	var trail := MultiMeshInstance3D.new()
	trail.multimesh = multimesh
	trail.top_level = true  # stays on the floor while the echo walks
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	trail.global_transform = Transform3D.IDENTITY


func _hologram(tint: Color, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("strength", strength)
	m.set_meta("strength", strength)
	_materials.append(m)
	return m


func _set_all(parameter: StringName, value: Variant) -> void:
	for m in _materials:
		m.set_shader_parameter(parameter, value)


## Build the echo up from its feet with a bright scan line and a burst of sparks
## (played when a take becomes an echo).
func materialize(seconds := 0.7) -> void:
	_reveal = 0.0
	_set_all(&"reveal", 0.0)
	add_child(Effects.burst(Palette.ECHO_BLUE, 36, 1.0, Vector3(0, 0.9, 0)))
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		_reveal = v
		_set_all(&"reveal", v), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Echoes live under the room root, which sits at the world origin, so local = world position.
func show_tick(tick: int) -> void:
	position = data.position_at(tick)
	rotation.y = data.yaw_at(tick)
	var step := position - _last_position
	_last_position = position
	if _model:
		# A jump of more than a step means a rewind, not walking.
		var velocity := step / TICK if step.length() < 0.5 else Vector3.ZERO
		_model.animate(velocity, absf(velocity.y) < 0.5, TICK)
	if _materials.is_empty():
		return
	# Dim slightly once the recording has ended and the echo is just holding its pose.
	var fade := 1.0 if tick < data.frame_count() else 0.7
	for m in _materials:
		m.set_shader_parameter(&"strength", float(m.get_meta("strength")) * fade)
	if _reveal < 1.0:
		_set_all(&"base_y", global_position.y)
