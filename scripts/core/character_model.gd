class_name CharacterModel
extends Node3D
## The figure used for the player and for echoes: a slim exo-suit with a helmet visor and a
## glowing ring on the back (the time device). Built from low-poly primitives in code.
## Feet at y = 0, about 1.8 m tall (before the owner's scale), facing -Z.
##
## Procedural animation driven only by what the body really does (movement, on_floor,
## interact events), and fully deterministic: the same inputs from a reset() give the same
## pose on every tick. That is what keeps an echo in step with the take it replays.
##   Gait: the cycle advances with distance walked (not time), and each foot is placed by
##   two-bone IK: a planted foot slides back exactly as fast as the body moves forward, so
##   feet don't skate; the swinging foot lifts in an arc. The hips drop when the feet are
##   apart and rise over the standing leg, which gives the natural bob.
##   Blends: idle <-> walk <-> run by speed, lean into turns and on speeding up, take-off
##   stretch, air tuck/reach, landing crouch (IK keeps the feet planted while the knees give).

signal step  ## a foot touched down (footstep sound)
signal landed(strength: float)  ## 0..1, after a fall

const THIGH := 0.46
const SHIN := 0.41
const ANKLE := 0.07  ## ankle joint to sole
const TOE := 0.19  ## ankle to tip of the boot (forward)
const HEEL := 0.09  ## ankle to back of the boot
const LEG := THIGH + SHIN
const HIP_SIDE := 0.11  ## hip joints sit this far either side of the centre line
const HIP_DROP := 0.04  ## hip joints sit this far below the hips pivot
const HIP_HEIGHT := LEG + ANKLE + HIP_DROP - 0.02  ## knees slightly soft when standing
const RUN_SPEED := 5.0
const INTERACT_SECONDS := 0.45

## Animation state (all smoothed, all reset by reset()).
var _move := 0.0  ## 0 = standing, 1 = full run
var _air := 0.0
var _fall := 0.0  ## 0 = rising, 1 = falling fast
var _land := 0.0  ## landing crouch, decays
var _takeoff := 0.0
var _interact := 0.0  ## counts down from 1
var _cycle := 0.0  ## gait cycle 0..1 (left foot), advanced by distance
var _time := 0.0
var _was_on_floor := true
var _last_vertical := 0.0
var _last_speed := 0.0
var _accel := 0.0  ## smoothed forward acceleration, for lean
var _lean := 0.0  ## smoothed turn bank
var _last_yaw := 0.0
var _fresh := true
var _plant_yaw := PackedFloat32Array([0.0, 0.0])  ## hip twist holding a planted foot while the body turns
var _foot := PackedFloat32Array([0.0, 0.0])  ## each foot's forward offset from the hip (local units)
var _liftoff := PackedFloat32Array([0.0, 0.0])  ## where the swinging foot left the floor
var _side := PackedFloat32Array([0.0, 0.0])  ## each foot's sideways offset (body moving sideways)
var _side_liftoff := PackedFloat32Array([0.0, 0.0])
var _planted := PackedByteArray([1, 1])
var _settling := -1  ## foot taking the settle step after stopping, or -1
var _settle_lift := PackedFloat32Array([0.0, 0.0])
var _energy := 0.0  ## suit-light boost, decays
var _recording := false

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _chest: Node3D
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _ankles: Array[Node3D] = []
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
	var hips := _pivot(model, Vector3(0, HIP_HEIGHT, 0))
	model._hips = hips
	_part(hips, _box(Vector3(0.34, 0.16, 0.2)), suit, Vector3(0, -0.02, 0))  # pelvis
	for side in [-1.0, 1.0]:
		var thigh := _pivot(hips, Vector3(HIP_SIDE * side, -HIP_DROP, 0))
		_part(thigh, _capsule(0.1, THIGH + 0.06), suit, Vector3(0, -THIGH / 2, 0))
		_part(thigh, _box(Vector3(0.15, 0.2, 0.06)), armor, Vector3(0, -THIGH * 0.45, -0.085))  # thigh plate
		var knee := _pivot(thigh, Vector3(0, -THIGH, 0))
		_part(knee, _box(Vector3(0.14, 0.15, 0.08)), armor, Vector3(0, 0.0, -0.08))  # knee guard
		_part(knee, _capsule(0.085, SHIN + 0.04), suit, Vector3(0, -SHIN / 2, 0))
		_part(knee, _box(Vector3(0.13, 0.2, 0.05)), armor, Vector3(0, -SHIN * 0.5, -0.07))  # shin guard
		var ankle := _pivot(knee, Vector3(0, -SHIN, 0))
		_part(ankle, _box(Vector3(0.15, 0.1, 0.27)), armor, Vector3(0, -ANKLE + 0.05, -0.05))  # boot
		_part(ankle, _box(Vector3(0.155, 0.025, 0.28)), suit, Vector3(0, -ANKLE + 0.0125, -0.05))  # sole
		model._thighs.append(thigh)
		model._knees.append(knee)
		model._ankles.append(ankle)
	var torso := _pivot(hips, Vector3.ZERO)
	model._torso = torso
	_part(torso, _cylinder(0.18, 0.09), armor, Vector3(0, 0.07, 0))  # belt
	var chest := _pivot(torso, Vector3(0, 0.3, 0))
	model._chest = chest
	_part(chest, _capsule(0.19, 0.5), suit, Vector3(0, 0.02, 0)).scale = Vector3(1.3, 1, 0.82)
	_part(chest, _box(Vector3(0.38, 0.26, 0.07)), armor, Vector3(0, 0.1, -0.15))  # chest plate
	_part(chest, _box(Vector3(0.24, 0.022, 0.02)), glow, Vector3(0, 0.05, -0.19))  # chest light
	_part(chest, _box(Vector3(0.3, 0.34, 0.13)), armor, Vector3(0, 0.07, 0.17))  # backpack
	var ring := _part(chest, _torus(0.11, 0.165), glow, Vector3(0, 0.09, 0.25))
	ring.rotation.x = PI / 2
	model._ring = ring
	for side in [-1.0, 1.0]:
		_part(chest, _sphere(0.09), armor, Vector3(0.25 * side, 0.24, 0)).scale = Vector3(1.25, 0.8, 1.15)  # shoulder pad
		var shoulder := _pivot(chest, Vector3(0.27 * side, 0.21, 0))
		_part(shoulder, _capsule(0.062, 0.3), suit, Vector3(0, -0.14, 0))
		var elbow := _pivot(shoulder, Vector3(0, -0.27, 0))
		_part(elbow, _capsule(0.056, 0.27), suit, Vector3(0, -0.12, 0))
		_part(elbow, _box(Vector3(0.085, 0.13, 0.1)), armor, Vector3(0, -0.11, -0.01))  # bracer
		_part(elbow, _sphere(0.06), armor, Vector3(0, -0.27, 0))  # glove
		model._shoulders.append(shoulder)
		model._elbows.append(elbow)
	_part(chest, _cylinder(0.065, 0.1), suit, Vector3(0, 0.33, 0))  # neck
	var head := _pivot(chest, Vector3(0, 0.45, 0))
	model._head = head
	_part(head, _sphere(0.135), armor, Vector3.ZERO).scale = Vector3(1.0, 1.08, 1.05)  # helmet
	_part(head, _sphere(0.125), glow, Vector3(0, 0.0, -0.04)).scale = Vector3(1.06, 0.42, 1.0)  # visor
	return model


## Back to the neutral standing pose with no history (the start of the timeline, tick 0).
## The player and every echo are reset together, so they animate identically from here.
func reset() -> void:
	_move = 0.0
	_air = 0.0
	_fall = 0.0
	_land = 0.0
	_takeoff = 0.0
	_interact = 0.0
	_cycle = 0.0
	_time = 0.0
	_was_on_floor = true
	_last_vertical = 0.0
	_last_speed = 0.0
	_accel = 0.0
	_lean = 0.0
	_fresh = true
	_plant_yaw = PackedFloat32Array([0.0, 0.0])
	_foot = PackedFloat32Array([0.0, 0.0])
	_liftoff = PackedFloat32Array([0.0, 0.0])
	_side = PackedFloat32Array([0.0, 0.0])
	_side_liftoff = PackedFloat32Array([0.0, 0.0])
	_planted = PackedByteArray([1, 1])
	_settling = -1
	_settle_lift = PackedFloat32Array([0.0, 0.0])


## The joint values that make up the pose, for tests that compare two bodies.
func pose() -> PackedFloat32Array:
	var values := PackedFloat32Array([_hips.position.y, _torso.rotation.x, _torso.rotation.z, sin(TAU * _cycle), cos(TAU * _cycle)])
	for i in 2:
		values.append_array([_thighs[i].rotation.x, _thighs[i].rotation.y, _thighs[i].rotation.z, _knees[i].rotation.x, _ankles[i].rotation.x,
				_shoulders[i].rotation.x, _elbows[i].rotation.x])
	return values


## Toe and heel of each boot sole in world space: [left toe, left heel, right toe, right heel].
## Tests use them to check feet stay on the floor and don't slide.
func sole_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for ankle in _ankles:
		points.append(ankle.to_global(Vector3(0, -ANKLE, -TOE)))
		points.append(ankle.to_global(Vector3(0, -ANKLE, HEEL)))
	return points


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


## One physics tick of animation. velocity is the body's real velocity (world space).
func animate(velocity: Vector3, on_floor: bool, delta: float) -> void:
	_time += delta
	var size := maxf(global_basis.get_scale().x, 0.01)
	var flat := Vector3(velocity.x, 0, velocity.z)
	var speed := flat.length()
	var forward := -global_basis.z.normalized()
	var advance := flat.dot(forward) * delta / size  # signed: playing a take backwards walks backwards
	var drift := flat.dot(global_basis.x.normalized()) * delta / size  # sideways while turning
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
	_land = move_toward(_land, 0.0, delta * 3.5)
	_takeoff = move_toward(_takeoff, 0.0, delta * 6.0)
	_interact = move_toward(_interact, 0.0, delta / INTERACT_SECONDS)
	_energy = move_toward(_energy, 0.0, delta * 1.6)
	# Turn bank and speed-up lean (both smoothed so direction changes flow).
	var yaw := global_rotation.y
	var yaw_step := 0.0 if _fresh else wrapf(yaw - _last_yaw, -PI, PI)
	var yaw_rate := yaw_step / delta
	_last_yaw = yaw
	_fresh = false
	_lean = lerpf(_lean, clampf(yaw_rate * speed * 0.04, -0.25, 0.25), 1.0 - exp(-8.0 * delta))
	_accel = lerpf(_accel, clampf((speed - _last_speed) / delta / 40.0, -1.0, 1.0), 1.0 - exp(-12.0 * delta))
	_last_speed = speed

	var ground := 1.0 - _air
	var run := smoothstep(0.45, 0.85, _move)
	var gait := smoothstep(0.02, 0.2, _move)  # how much of the walk cycle shows
	# Step length grows with speed; the cycle (two steps) advances with distance walked.
	var step_length := clampf(0.3 + speed * 0.13, 0.3, 0.95) / size
	var duty := lerpf(0.62, 0.5, run)  # share of the cycle a foot is planted
	if ground > 0.5:
		var previous := _cycle
		_cycle = fposmod(_cycle + advance / (2.0 * step_length), 1.0)
		if gait > 0.3 and _crossed(previous, _cycle, advance):
			step.emit()

	# Idle life, faded out as movement takes over.
	var idle := (1.0 - _move) * ground
	var breathe := sin(_time * 1.9)
	var sway := sin(_time * 0.55)

	# Foot targets (hip space: forward, lift) from the cycle, then hip height so the planted
	# foot reaches the floor, then two-bone IK per leg.
	var targets: Array[Vector2] = []
	var toe: Array[float] = []
	var stand := HIP_HEIGHT
	for i in 2:
		var u := fposmod(_cycle + 0.5 * i, 1.0)
		var lift := 0.0
		var pitch := 0.0
		if ground <= 0.5:  # airborne: feet gather under the body, ready to land
			_foot[i] = lerpf(_foot[i], 0.0, 1.0 - exp(-10.0 * delta))
			_liftoff[i] = _foot[i]
			_side[i] = lerpf(_side[i], 0.0, 1.0 - exp(-10.0 * delta))
			_side_liftoff[i] = _side[i]
			_planted[i] = 0
		elif u < duty:  # planted: stays where it touched down while the body passes over it
			var t := u / duty
			_planted[i] = 1
			_foot[i] -= advance
			_side[i] -= drift
			_plant_yaw[i] = clampf(_plant_yaw[i] - yaw_step, -0.7, 0.7)  # and twists against body turns
			pitch = -smoothstep(0.75, 1.0, t) * 0.35  # heel rises before push-off
		else:  # swinging from where it lifted off to the next landing spot, in an arc
			if _planted[i] == 1:
				_liftoff[i] = _foot[i]
				_side_liftoff[i] = _side[i]
				_planted[i] = 0
			var t := (u - duty) / (1.0 - duty)
			_plant_yaw[i] = move_toward(_plant_yaw[i], 0.0, delta * 8.0)  # unwinds while in the air
			_foot[i] = lerpf(_liftoff[i], step_length * duty * gait, smoothstep(0.0, 1.0, t))
			_side[i] = lerpf(_side_liftoff[i], 0.0, smoothstep(0.0, 1.0, t))
			lift = sin(PI * t) * lerpf(0.09, 0.22, run)
			pitch = (1.0 - t) * -0.5 + smoothstep(0.7, 1.0, t) * 0.15
		# Standing still: one settle step at a time (the far foot lifts and sets down under the
		# hip, then the other) instead of both feet skating back across the floor.
		var settle_up := 0.0
		if gait < 0.05 and ground > 0.5:
			if _settling == -1:
				var off := [absf(_foot[0]) + absf(_side[0]), absf(_foot[1]) + absf(_side[1])]
				var far := 0 if off[0] >= off[1] else 1
				if off[far] > 0.04:
					_settling = far
			if _settling == i:
				_foot[i] = move_toward(_foot[i], 0.0, delta * 1.6)
				_side[i] = move_toward(_side[i], 0.0, delta * 1.6)
				_liftoff[i] = _foot[i]
				_side_liftoff[i] = _side[i]
				var left := absf(_foot[i]) + absf(_side[i])
				settle_up = minf(0.06, left * 0.4)
				if left < 0.001:
					_settling = -1
		elif _settling == i:
			_settling = -1
		_settle_lift[i] = lerpf(_settle_lift[i], settle_up, 1.0 - exp((-25.0 if gait < 0.05 else -75.0) * delta))
		_foot[i] = clampf(_foot[i], -0.55, 0.55)
		_side[i] = clampf(_side[i], -0.3, 0.3)
		var f := _foot[i]
		var cycle_lift := lift * gait * ground
		lift = cycle_lift + _settle_lift[i] * ground
		pitch *= gait * ground
		# The foot rolls over its toe (heel up) or heel (toe up), so the ankle rises with it.
		var roll := TOE * sin(-pitch) if pitch < 0.0 else HEEL * sin(pitch)
		var pivot_shift := TOE * (1.0 - cos(pitch)) if pitch < 0.0 else -HEEL * (1.0 - cos(pitch))
		# The hips sit to the side of the body's turning axis: a twisted leg also has to reach
		# a little forward or back to keep its foot where it was planted.
		var turn_shift := HIP_SIDE * (-1.0 if i == 0 else 1.0) * sin(_plant_yaw[i])
		targets.append(Vector2(f + pivot_shift + turn_shift, lift + roll))
		toe.append(pitch)
		# Planted (or the standing foot while the other settles): the hips must be low enough for
		# this leg to reach the floor.
		if cycle_lift < 0.001 or (gait < 0.05 and _settling != i):
			var reach_sq := pow(f + pivot_shift + turn_shift, 2) + _side[i] * _side[i]
			stand = minf(stand, sqrt(maxf(LEG * LEG * 0.985 - reach_sq, 0.01)) + ANKLE + HIP_DROP + roll)
	var crouch := _land * 0.2 + _interact_curve() * 0.05
	var hip_y := minf(HIP_HEIGHT, stand) - crouch + _takeoff * 0.05
	_hips.position = Vector3(sway * 0.025 * idle, hip_y, 0)

	# Air pose: rising = knees tucked, falling = legs reach down, arms out for balance.
	var tuck := _air * (1.0 - _fall)
	var reach := _air * _fall
	var press := _interact_curve()
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var target := targets[i]
		# The leg's plane tilts sideways to reach a foot planted out to the side, so the IK
		# solves for the tilted length; otherwise the tilt lifts the foot off the floor.
		var down := hip_y - HIP_DROP - ANKLE - target.y
		var out_side := _side[i] * (1.0 - _air)
		var ik := _solve(target.x, sqrt(down * down + out_side * out_side))
		var air_thigh := tuck * (0.75 - 0.35 * side) + reach * 0.15 * side
		var air_knee := -(0.15 + tuck * (1.2 - 0.3 * side) + reach * 0.2)
		_thighs[i].rotation.x = lerpf(ik.x, air_thigh, _air)
		_knees[i].rotation.x = lerpf(ik.y, air_knee, _air)
		_ankles[i].rotation.x = -(_thighs[i].rotation.x + _knees[i].rotation.x) * ground + toe[i] + reach * 0.3
		# Sideways: the thigh swings out/in so a planted foot holds its spot (and the hips' idle shift).
		var spread := atan2(out_side, down)
		_thighs[i].rotation.z = spread - sway * 0.025 * idle / LEG
		_ankles[i].rotation.z = -spread  # sole stays flat
		if ground < 0.5:
			_plant_yaw[i] = move_toward(_plant_yaw[i], 0.0, delta * 8.0)
		_thighs[i].rotation.y = _plant_yaw[i] * gait * ground
		# Arms swing against the leg on the same side.
		var swing := -target.x / maxf(step_length, 0.01) * lerpf(0.55, 0.9, run) * gait * ground
		var out := 0.07 + reach * 0.6 + tuck * 0.25 + idle * 0.03 * sin(_time * 1.3 + i)
		_shoulders[i].rotation.x = swing - tuck * 0.3 - _land * 0.4
		_shoulders[i].rotation.z = out * (-1.0 if i == 0 else 1.0)
		_elbows[i].rotation.x = 0.2 + run * 1.0 * gait + tuck * 0.5 + idle * 0.05 * breathe  # forearm forward
	# Right arm reaches forward and presses during an interaction.
	_shoulders[1].rotation.x = lerpf(_shoulders[1].rotation.x, 1.25, press)
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, 0.2, press)

	# Negative x = lean forward. Shoulders twist against the hips with each step.
	var twist := (targets[0].x - targets[1].x) / maxf(2.0 * step_length * duty, 0.01)
	_torso.rotation.x = -(lerpf(0.04, 0.22, run) * gait + maxf(_accel, 0.0) * 0.12 + press * 0.12 + _land * 0.3 - _takeoff * 0.08)
	_torso.rotation.y = -twist * lerpf(0.08, 0.16, run) * gait * ground
	_torso.rotation.z = sway * 0.015 * idle + _lean  # upper body banks into turns; feet stay flat
	_chest.scale = Vector3(1.0, 1.0 + breathe * 0.012 * idle, 1.0 + breathe * 0.02 * idle)
	_head.rotation.y = (sin(_time * 0.37) * 0.3 + sin(_time * 0.93) * 0.08) * idle + twist * 0.06 * gait
	_head.rotation.x = -_torso.rotation.x * 0.7 + sin(_time * 0.29) * 0.06 * idle - press * 0.25
	_ring.rotate_object_local(Vector3.UP, delta * (1.5 + speed + _energy * 12.0 + (6.0 if _recording else 0.0)))
	_update_glow()


## Two-bone IK in the leg's plane: hip -> ankle target `forward` ahead and `down` below.
## Returns (thigh angle, knee angle); the knee always bends backwards.
static func _solve(forward: float, down: float) -> Vector2:
	var distance := clampf(Vector2(forward, down).length(), 0.2, LEG * 0.999)
	var inner := acos(clampf((THIGH * THIGH + SHIN * SHIN - distance * distance) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var offset := acos(clampf((THIGH * THIGH + distance * distance - SHIN * SHIN) / (2.0 * THIGH * distance), -1.0, 1.0))
	return Vector2(atan2(forward, down) + offset, -(PI - inner))


## Did the left or right foot just touch down (its cycle passed 0 or 0.5)?
static func _crossed(previous: float, now: float, advance: float) -> bool:
	if advance <= 0.0:
		return false
	return floor(previous * 2.0) != floor(now * 2.0) or now < previous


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
		m.radial_segments = Scenery.segments(12)
		m.rings = 3
		return m)


static func _sphere(radius: float) -> Mesh:
	return _cached("s%s" % radius, func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2
		m.radial_segments = Scenery.segments(14)
		m.rings = Scenery.segments(7)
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
		m.radial_segments = Scenery.segments(14)
		m.rings = 1
		return m)


static func _torus(inner: float, outer: float) -> Mesh:
	return _cached("t%s,%s" % [inner, outer], func() -> Mesh:
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = Scenery.segments(18)
		m.ring_segments = Scenery.segments(6)
		return m)
