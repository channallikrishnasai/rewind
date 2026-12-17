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
