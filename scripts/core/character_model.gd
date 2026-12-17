class_name CharacterModel
extends Node3D
## The figure used for the player and for echoes: a slim exo-suit with a helmet visor and a
## glowing ring on the back (the time device). Built from low-poly primitives in code.
## Feet at y = 0, about 1.8 m tall, facing -Z.
##
## Procedural animation, driven only by what the body actually does (velocity, on_floor,
## interact events), so an echo replaying a recording animates exactly like the original:
##   idle (breathing, weight shift, looking around) <-> walk <-> run, blended by speed;
##   take-off stretch, airborne tuck/reach, landing crouch scaled by impact; interact reach.
## Every pose value is smoothed, so states blend instead of snapping.

signal step  ## a foot touched down (footstep sound)
signal landed(strength: float)  ## 0..1, after a fall

const THIGH := 0.46
const SHIN := 0.44
const RUN_SPEED := 5.0
const INTERACT_SECONDS := 0.45

## Animation state, all smoothed.
var _move := 0.0  ## 0 = standing, 1 = full run
var _air := 0.0
var _fall := 0.0  ## 0 = rising, 1 = falling fast
var _land := 0.0  ## landing crouch, decays
var _takeoff := 0.0
var _interact := 0.0  ## counts down from 1
var _phase := 0.0
var _time := 0.0
var _was_on_floor := true
var _last_vertical := 0.0
var _energy := 0.0  ## suit-light boost, decays
var _recording := false

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _chest: Node3D
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _ring: Node3D
## Only set for lit (StandardMaterial3D) suits; holograms are handled by EchoController.
var _glow: StandardMaterial3D
var _glow_base := 0.0
var _glow_color := Color.WHITE
var _pulse_color := Color.WHITE


## suit = soft parts, armor = plates and helmet, glow = visor, chest line and ring.
static func build(suit: Material, armor: Material, glow: Material) -> CharacterModel:
	var model := CharacterModel.new()
	model.name = "Model"
	if glow is StandardMaterial3D:
		model._glow = glow
		model._glow_base = (glow as StandardMaterial3D).emission_energy_multiplier
		model._glow_color = (glow as StandardMaterial3D).emission
	var hips := _pivot(model, Vector3(0, THIGH + SHIN, 0))
	model._hips = hips
	for side in [-1.0, 1.0]:
		var thigh := _pivot(hips, Vector3(0.13 * side, 0, 0))
		_part(thigh, _capsule(0.105, THIGH + 0.08), suit, Vector3(0, -THIGH / 2, 0))
		var knee := _pivot(thigh, Vector3(0, -THIGH, 0))
		_part(knee, _box(Vector3(0.16, 0.18, 0.1)), armor, Vector3(0, 0.0, -0.08))  # knee guard
		_part(knee, _capsule(0.095, SHIN), suit, Vector3(0, -SHIN / 2, 0))
		_part(knee, _box(Vector3(0.19, 0.13, 0.3)), armor, Vector3(0, -SHIN + 0.02, -0.04))  # boot
		model._thighs.append(thigh)
		model._knees.append(knee)
	var torso := _pivot(hips, Vector3.ZERO)
	model._torso = torso
	_part(torso, _cylinder(0.21, 0.1), armor, Vector3(0, 0.02, 0))  # belt
	var chest := _pivot(torso, Vector3(0, 0.28, 0))
	model._chest = chest
	_part(chest, _capsule(0.22, 0.62), suit, Vector3.ZERO).scale = Vector3(1.25, 1, 0.85)
	_part(chest, _box(Vector3(0.42, 0.3, 0.08)), armor, Vector3(0, 0.1, -0.17))  # chest plate
	_part(chest, _box(Vector3(0.28, 0.025, 0.02)), glow, Vector3(0, 0.06, -0.215))  # chest light
	_part(chest, _box(Vector3(0.34, 0.4, 0.15)), armor, Vector3(0, 0.06, 0.19))  # backpack
	var ring := _part(chest, _torus(0.13, 0.19), glow, Vector3(0, 0.08, 0.29))
	ring.rotation.x = PI / 2
	model._ring = ring
	for side in [-1.0, 1.0]:
		_part(chest, _sphere(0.12), armor, Vector3(0.29 * side, 0.27, 0))  # shoulder pad
		var shoulder := _pivot(chest, Vector3(0.31 * side, 0.24, 0))
		_part(shoulder, _capsule(0.07, 0.32), suit, Vector3(0, -0.15, 0))
		var elbow := _pivot(shoulder, Vector3(0, -0.29, 0))
		_part(elbow, _capsule(0.065, 0.3), suit, Vector3(0, -0.14, 0))
		_part(elbow, _box(Vector3(0.1, 0.14, 0.12)), armor, Vector3(0, -0.12, -0.01))  # bracer
		_part(elbow, _sphere(0.075), armor, Vector3(0, -0.3, 0))  # glove
		model._shoulders.append(shoulder)
		model._elbows.append(elbow)
	var head := _pivot(chest, Vector3(0, 0.46, 0))
	model._head = head
	_part(head, _sphere(0.17), armor, Vector3.ZERO)
	_part(head, _sphere(0.155), glow, Vector3(0, 0.0, -0.05)).scale = Vector3(1.05, 0.42, 1.0)  # visor
	return model


## Play the reach-and-press motion (a lever pull). Echoes call it from their recorded events.
func interact() -> void:
	_interact = 1.0


## Suit lights flare in a colour and fade back (record start, rewind).
func pulse(color: Color) -> void:
	_energy = 1.0
	_pulse_color = color


## While recording, suit lights breathe faster in echo blue.
func set_recording(on: bool) -> void:
	_recording = on


## One physics tick of animation. velocity is the body's real velocity.
func animate(velocity: Vector3, on_floor: bool, delta: float) -> void:
	_time += delta
	var speed := Vector2(velocity.x, velocity.z).length()
	_move = lerpf(_move, clampf(speed / RUN_SPEED, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	_air = lerpf(_air, 0.0 if on_floor else 1.0, 1.0 - exp(-16.0 * delta))
	_fall = lerpf(_fall, clampf(-velocity.y / 5.0, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	if on_floor and not _was_on_floor and _last_vertical < -2.0:
		_land = clampf(-_last_vertical / 8.0, 0.35, 1.0)
		landed.emit(_land)
	if not on_floor and _was_on_floor and velocity.y > 1.0:
		_takeoff = 1.0
	_was_on_floor = on_floor
	_last_vertical = velocity.y
	_land = move_toward(_land, 0.0, delta * 4.0)
	_takeoff = move_toward(_takeoff, 0.0, delta * 6.0)
	_interact = move_toward(_interact, 0.0, delta / INTERACT_SECONDS)
	_energy = move_toward(_energy, 0.0, delta * 1.6)

	# Gait: phase speed follows real speed so feet don't slide; run blends in above ~half speed.
	var run := smoothstep(0.45, 0.85, _move)
	var previous_phase := _phase
	_phase += delta * (2.5 + speed * 1.75)
	var ground := 1.0 - _air
	var stride := lerpf(0.5, 0.85, run) * _move * ground
	var s := sin(_phase)
	var c := cos(_phase)
	if ground > 0.5 and _move > 0.15 and floor(previous_phase / PI) != floor(_phase / PI):
		step.emit()

	# Idle life, faded out as movement takes over.
	var idle := (1.0 - _move) * ground
	var breathe := sin(_time * 1.9)
	var sway := sin(_time * 0.55)

	# Crouch from landing; feet stay planted by bending knee = 2 x hip.
	var crouch := _land * 0.16 + _interact_curve() * 0.04
	var bend := acos(clampf(1.0 - crouch / (THIGH + SHIN), -1.0, 1.0))
	var bob := absf(s) * lerpf(0.03, 0.06, run) * _move * ground
	_hips.position = Vector3(sway * 0.02 * idle, THIGH + SHIN - crouch + bob + _takeoff * 0.04, 0)

	# Air pose: rising = knees tucked, falling = legs reach down, arms out for balance.
	var tuck := _air * (1.0 - _fall)
	var reach := _air * _fall
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var leg_swing := s * stride * side
		var knee_lift := maxf(0.0, side * c) * lerpf(0.5, 1.1, run) * _move * ground
		_thighs[i].rotation.x = leg_swing + bend + tuck * (0.75 - 0.35 * side) + reach * 0.15 * side
		_knees[i].rotation.x = -(0.08 + knee_lift + 2.0 * bend + tuck * (1.2 - 0.3 * side) + reach * 0.2)
		_thighs[i].rotation.z = sway * 0.02 * idle * side
		var arm_swing := -s * stride * side * 0.9
		var out := 0.08 + reach * 0.6 + tuck * 0.25 + idle * 0.03 * sin(_time * 1.3 + i)
		_shoulders[i].rotation.x = arm_swing - tuck * 0.3 - _land * 0.4
		_shoulders[i].rotation.z = out * (-1.0 if i == 0 else 1.0)
		_elbows[i].rotation.x = 0.25 + run * 0.9 * _move + tuck * 0.5 + idle * 0.05 * breathe  # forearm forward
	# Right arm reaches forward and presses during an interaction.
	var press := _interact_curve()
	_shoulders[1].rotation.x = lerpf(_shoulders[1].rotation.x, 1.25, press)
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, 0.2, press)

	# Negative x = lean forward.
	_torso.rotation.x = -(lerpf(0.03, 0.2, run) * _move + press * 0.12 + _land * 0.25 - _takeoff * 0.08)
	_torso.rotation.y = s * 0.12 * _move * ground
	_torso.rotation.z = s * 0.035 * _move * ground + sway * 0.015 * idle
	_chest.scale = Vector3(1.0, 1.0 + breathe * 0.012 * idle, 1.0 + breathe * 0.02 * idle)
	_head.rotation.y = (sin(_time * 0.37) * 0.3 + sin(_time * 0.93) * 0.08) * idle
	_head.rotation.x = -_torso.rotation.x * 0.6 + sin(_time * 0.29) * 0.06 * idle - press * 0.25
	_ring.rotate_object_local(Vector3.UP, delta * (1.5 + speed + _energy * 12.0 + (6.0 if _recording else 0.0)))
	_update_glow()


func _interact_curve() -> float:
	return sin(PI * (1.0 - _interact)) if _interact > 0.0 else 0.0


func _update_glow() -> void:
	if _glow == null:
		return
	var color := _glow_color.lerp(Palette.ECHO_BLUE, 0.7) if _recording else _glow_color
	var level := _glow_base * (1.0 + (0.35 * sin(_time * 9.0) if _recording else 0.08 * sin(_time * 2.0)))
	_glow.emission = color.lerp(_pulse_color, _energy)
	_glow.albedo_color = _glow.emission
	_glow.emission_energy_multiplier = level + _energy * 4.0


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


## Meshes are shared between every character (built once).
static var _meshes := {}


static func _cached(key: String, make: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = make.call()
	return _meshes[key]


static func _capsule(radius: float, height: float) -> Mesh:
	return _cached("c%s,%s" % [radius, height], func() -> Mesh:
		var m := CapsuleMesh.new()
		m.radius = radius
		m.height = height
		m.radial_segments = 12
		m.rings = 3
		return m)


static func _sphere(radius: float) -> Mesh:
	return _cached("s%s" % radius, func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2
		m.radial_segments = 14
		m.rings = 7
		return m)


static func _box(size: Vector3) -> Mesh:
	return _cached("b%s" % size, func() -> Mesh:
		var m := BoxMesh.new()
		m.size = size
		return m)


static func _cylinder(radius: float, height: float) -> Mesh:
	return _cached("y%s,%s" % [radius, height], func() -> Mesh:
		var m := CylinderMesh.new()
		m.top_radius = radius
		m.bottom_radius = radius
		m.height = height
		m.radial_segments = 14
		m.rings = 1
		return m)


static func _torus(inner: float, outer: float) -> Mesh:
	return _cached("t%s,%s" % [inner, outer], func() -> Mesh:
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 18
		m.ring_segments = 6
		return m)
