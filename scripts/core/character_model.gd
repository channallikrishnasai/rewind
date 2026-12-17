class_name CharacterModel
extends Node3D
## The figure used for the player and for echoes: a slim exo-suit with a helmet visor and a
## glowing ring on the back (the time device). Built from low-poly primitives in code.
## Feet at y = 0, about 1.8 m tall, facing -Z. animate() swings arms and legs from the
## walking speed, so echoes walk exactly the way the player did.

var _torso: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _ring: Node3D
var _phase := 0.0
var _time := 0.0


## suit = soft parts, armor = plates and helmet, glow = visor, chest line and ring.
static func build(suit: Material, armor: Material, glow: Material) -> CharacterModel:
	var model := CharacterModel.new()
	model.name = "Model"
	for side in [-1.0, 1.0]:
		var leg := _pivot(model, Vector3(0.13 * side, 0.92, 0))
		_part(leg, _capsule(0.1, 0.86), suit, Vector3(0, -0.43, 0))
		_part(leg, _box(Vector3(0.19, 0.13, 0.3)), armor, Vector3(0, -0.86, -0.04))
		_part(leg, _box(Vector3(0.16, 0.22, 0.1)), armor, Vector3(0, -0.4, -0.08))  # knee guard
		model._legs.append(leg)
	var torso := _pivot(model, Vector3(0, 0.92, 0))
	model._torso = torso
	var chest := _part(torso, _capsule(0.22, 0.62), suit, Vector3(0, 0.28, 0))
	chest.scale = Vector3(1.25, 1, 0.85)
	_part(torso, _cylinder(0.21, 0.09), armor, Vector3(0, 0.02, 0))  # belt
	_part(torso, _box(Vector3(0.42, 0.3, 0.08)), armor, Vector3(0, 0.38, -0.17))  # chest plate
	_part(torso, _box(Vector3(0.28, 0.025, 0.02)), glow, Vector3(0, 0.34, -0.215))  # chest light
	_part(torso, _box(Vector3(0.34, 0.4, 0.15)), armor, Vector3(0, 0.34, 0.19))  # backpack
	var ring := _part(torso, _torus(0.13, 0.19), glow, Vector3(0, 0.36, 0.29))
	ring.rotation.x = PI / 2
	model._ring = ring
	for side in [-1.0, 1.0]:
		_part(torso, _sphere(0.12), armor, Vector3(0.29 * side, 0.55, 0))  # shoulder pad
		var arm := _pivot(torso, Vector3(0.31 * side, 0.52, 0))
		_part(arm, _capsule(0.07, 0.58), suit, Vector3(0, -0.28, 0))
		_part(arm, _sphere(0.08), armor, Vector3(0, -0.58, 0))  # glove
		model._arms.append(arm)
	var head := _pivot(torso, Vector3(0, 0.74, 0))
	_part(head, _sphere(0.17), armor, Vector3.ZERO)
	var visor := _part(head, _sphere(0.155), glow, Vector3(0, 0.0, -0.05))
	visor.scale = Vector3(1.05, 0.42, 1.0)
	return model


## Walk cycle from the body's velocity. Call once per physics tick.
func animate(velocity: Vector3, on_floor: bool, delta: float) -> void:
	_time += delta
	var speed := Vector2(velocity.x, velocity.z).length()
	var amount := clampf(speed / 5.0, 0.0, 1.0)
	_phase += delta * (3.0 + speed * 1.8)
	var swing := sin(_phase) * 0.75 * amount
	var tuck := 0.0 if on_floor else 0.45  # knees up in the air
	_legs[0].rotation.x = swing + tuck
	_legs[1].rotation.x = -swing + tuck * 0.6
	_arms[0].rotation.x = -swing * 0.8 - tuck * 0.5
	_arms[1].rotation.x = swing * 0.8 - tuck * 0.5
	var bob := absf(sin(_phase)) * 0.045 * amount + sin(_time * 2.0) * 0.008 * (1.0 - amount)
	_torso.position.y = 0.92 + bob
	_torso.rotation.x = -0.12 * amount  # lean into the run
	_ring.rotate_object_local(Vector3.UP, delta * (1.5 + speed))


static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


static func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 3
	return m


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2
	m.radial_segments = 14
	m.rings = 7
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 14
	m.rings = 1
	return m


static func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 18
	m.ring_segments = 6
	return m
