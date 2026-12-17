class_name EchoController
extends Node3D
## A holographic past self. Plays back one TimelineData: its position each tick comes from
## the recording (not from physics), so it can never drift. It has no collision: it can't
## block the player, but pressure plates still count it as standing on them.

const SHADER := preload("res://assets/shaders/hologram.gdshader")

var data: TimelineData
var _material: ShaderMaterial
var _reveal := 1.0


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("tint", Palette.ECHO_BLUE)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	body.material_override = _material
	add_child(body)
	var visor := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.15, 0.2)
	visor.mesh = box
	visor.position = Vector3(0, 1.45, -0.35)
	visor.material_override = _material
	add_child(visor)


## Build the echo up from its feet with a bright scan line (played when a take becomes an echo).
func materialize(seconds := 0.7) -> void:
	_reveal = 0.0
	_material.set_shader_parameter("reveal", 0.0)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		_reveal = v
		_material.set_shader_parameter("reveal", v), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Echoes live under the room root, which sits at the world origin, so local = world position.
func show_tick(tick: int) -> void:
	position = data.position_at(tick)
	rotation.y = data.yaw_at(tick)
	if _material:
		# Dim slightly once the recording has ended and the echo is just holding its pose.
		_material.set_shader_parameter("strength", 1.0 if tick < data.frame_count() else 0.7)
		if _reveal < 1.0:
			_material.set_shader_parameter("base_y", global_position.y)
