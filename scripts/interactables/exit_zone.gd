class_name ExitZone
extends Node3D
## The room is complete when the live player steps inside (echoes don't count).

const SHADER := preload("res://assets/shaders/hologram.gdshader")

@export var size := Vector3(2.4, 3.0, 2.4)


func _ready() -> void:
	var beam := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = size.x * 0.45
	cylinder.bottom_radius = size.x * 0.45
	cylinder.height = size.y
	beam.mesh = cylinder
	beam.position.y = size.y / 2
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tint", Palette.WHITE)
	material.set_shader_parameter("strength", 0.6)
	beam.material_override = material
	add_child(beam)
	add_child(Palette.box_mesh(Vector3(size.x, 0.03, size.z), Palette.mat(Palette.WHITE, 2.0), Vector3(0, 0.015, 0)))


func contains(point: Vector3) -> bool:
	var local := point - global_position
	return absf(local.x) <= size.x / 2 and absf(local.z) <= size.z / 2 and local.y > -0.5 and local.y < size.y
