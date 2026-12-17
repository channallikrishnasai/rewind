class_name EchoController
extends Node3D
## A holographic past self. Plays back one TimelineData: its position each tick comes from
## the recording (not from physics), so it can never drift. It has no collision: it can't
## block the player, but pressure plates still count it as standing on them.
## Its body animation is derived from the same recording (movement + recorded events), so it
## only ever shows what was really recorded.

const SHADER := preload("res://assets/shaders/hologram.gdshader")
const TICK := 1.0 / 60.0
const BUILDUP_SECONDS := 0.22

var data: TimelineData
## Body and bright parts (visor, ring) share the effect settings; kept in step together.
var _materials: Array[ShaderMaterial] = []
var _model: CharacterModel
var _light: OmniLight3D
var _reveal := 1.0
var _last_position := Vector3.ZERO


func _ready() -> void:
	var body := _hologram(Palette.ECHO_BLUE, 1.0)
	var bright := _hologram(Palette.ECHO_BLUE.lightened(0.35), 2.2)
	_model = CharacterModel.build(body, body, bright)
	_model.scale = Vector3.ONE * 1.1
	add_child(_model)
	_light = OmniLight3D.new()
	_light.light_color = Palette.ECHO_BLUE
	_light.light_energy = 0.7
	_light.omni_range = 2.2
	_light.position.y = 1.1
	add_child(_light)
	var motes := Effects.motes(Palette.ECHO_BLUE.lightened(0.3), 8, Vector3(0.35, 0.8, 0.35), 0.25, 0.05)
	motes.position.y = 0.9
	add_child(motes)
	_build_trail()


func _hologram(tint: Color, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("glitch", 1.0)
	m.set_meta("strength", strength)
	_materials.append(m)
	return m


func _set_all(parameter: StringName, value: Variant) -> void:
	for m in _materials:
		m.set_shader_parameter(parameter, value)


func play_interact() -> void:
	if _model:
		_model.interact()


## Appear: energy gathers at the feet (ring + sparks), then the body builds up from the floor
## with a bright scan line. Played when a take becomes an echo; purely visual, the echo is
## already following its timeline underneath.
func materialize(seconds := 0.6) -> void:
	_reveal = 0.0
	_set_all(&"reveal", 0.0)
	add_child(Effects.ring(Palette.ECHO_BLUE.lightened(0.3), 3.0, BUILDUP_SECONDS + 0.2, Vector3(0, 0.05, 0)))
	add_child(Effects.burst(Palette.ECHO_BLUE, 30, 0.9, Vector3(0, 0.3, 0), 0.6))
	Sfx.play(&"echo_spawn")
	var tween := create_tween()
	tween.tween_interval(BUILDUP_SECONDS)
	tween.tween_method(func(v: float) -> void:
		_reveal = v
		_set_all(&"reveal", v), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Disappear (echoes cleared): leave the manager immediately, then dissolve top-down into
## violet-blue particles where it stood and free itself.
func vanish() -> void:
	var room := get_parent().get_parent() as Node3D
	var where := global_transform
	get_parent().remove_child(self)
	if room == null:
		queue_free()
		return
	room.add_child(self)
	global_transform = where
	Sfx.play(&"echo_vanish")
	room.add_child(Effects.burst(Palette.VIOLET, 24, 0.8, where.origin + Vector3.UP * 0.9, 0.5))
	room.add_child(Effects.burst(Palette.ECHO_BLUE, 24, 0.8, where.origin + Vector3.UP * 0.9, 0.5))
	_reveal = 0.999
	_set_all(&"base_y", where.origin.y)
	var tween := create_tween().set_parallel()
	tween.tween_method(func(v: float) -> void: _set_all(&"reveal", v), 1.0, 0.0, 0.4).set_ease(Tween.EASE_IN)
	tween.tween_property(_light, "light_energy", 0.0, 0.4)
	tween.chain().tween_callback(queue_free)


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


## Echoes live under the room root, which sits at the world origin, so local = world position.
func show_tick(tick: int) -> void:
	position = data.position_at(tick)
	rotation.y = data.yaw_at(tick)
	var step := position - _last_position
	_last_position = position
	if _model:
		if tick == 0:
			_model.reset()  # same start pose as the player at tick 0, so every tick matches
		else:
			# A jump of more than a step means a rewind, not walking.
			var velocity := step / TICK if step.length() < 0.5 else Vector3.ZERO
			_model.animate(velocity, data.grounded_at(tick), TICK)
	if _materials.is_empty():
		return
	# Dim slightly once the recording has ended and the echo is just holding its pose.
	var fade := 1.0 if tick < data.frame_count() else 0.7
	for m in _materials:
		m.set_shader_parameter(&"strength", float(m.get_meta("strength")) * fade)
	if _reveal < 1.0:
		_set_all(&"base_y", global_position.y)
