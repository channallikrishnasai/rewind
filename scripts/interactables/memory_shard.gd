class_name MemoryShard
extends TemporalInteractable
## Optional collectible holding a story log. Only the live player can pick it up.
## Reset rule: un-collected on every rewind; it only counts if you finish the room with it.

const PICKUP_RADIUS := 1.0

var collected := false
var _gem: MeshInstance3D


func _ready() -> void:
	_gem = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.8
	mesh.radial_segments = 4
	mesh.rings = 2
	_gem.mesh = mesh
	_gem.material_override = Palette.mat(Palette.VIOLET, 3.0)
	add_child(_gem)


func reset_state() -> void:
	collected = false
	visible = true


func temporal_tick(world: TemporalWorld, tick: int) -> void:
	if collected:
		return
	_gem.rotation.y = tick * 0.04
	_gem.position.y = sin(tick * 0.05) * 0.1
	var chest := world.player.global_position + Vector3(0, 0.9, 0)
	if chest.distance_to(global_position) < PICKUP_RADIUS:
		collected = true
		visible = false
		Sfx.play(&"shard")
