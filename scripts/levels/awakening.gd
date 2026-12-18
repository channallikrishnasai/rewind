class_name Awakening
extends RefCounted
## Chapter 1, "Awakening": 20 rooms. 1-8 teach one idea each; 9-20 combine them, harder as they go.
## Every door's plate/lever is far enough away that you can't make it alone in time,
## so the intended number of echoes ("par") is really needed.

const ROOMS: Array[Dictionary] = [
	{
		"title": "Wake",
		"hint": "Move with {move}. Jump with {jump}. Walk into the light.",
		"par": 0,
		"log": "LOG 001 // Subject 001 revived. Memory: none. Temporal resonance: off the scale.",
	},
	{
		"title": "First Echo",
		"hint": "The door only stays open while the plate is held. Press {record}, stand on the plate, then press {rewind}. Your echo will hold it for you.",
		"par": 1,
		"log": "LOG 014 // The echoes are not recordings. They are you, a few seconds ago.",
	},
	{
		"title": "Two Plates",
		"hint": "This door needs both plates held at once. You can keep up to 3 echoes. Clear them with {clear} if you get stuck.",
		"par": 2,
		"log": "LOG 027 // Director's note: never let the subject hold more than three. The facility can't.",
	},
	{
		"title": "Timing",
		"hint": "Pull levers with {use}. This one opens the gate only for a moment. Let an echo pull it while you wait by the gate.",
		"par": 1,
		"log": "LOG 033 // Every rewind costs AETERNUM power. Somewhere above us, lights flicker.",
	},
	{
		"title": "Ascent",
		"hint": "Ride the lift. The bridge only holds while someone stands on the plate up there.",
		"par": 1,
		"log": "LOG 041 // Subject 001 volunteered. That is the part they will not tell you.",
	},
	{
		"title": "Chain",
		"hint": "Your echoes replay while you record. Build on what your past selves already did.",
		"par": 2,
		"log": "LOG 058 // Other subjects tried this. Their echoes never stopped walking.",
	},
	{
		"title": "Three Selves",
		"hint": "Three doors. Three echoes. That is all the past you can hold.",
		"par": 3,
		"log": "LOG 072 // The past can't be changed. But it can be persuaded.",
	},
	{
		"title": "Awakening",
		"hint": "Everything you have learned: hold the bridge, then time the gate.",
		"par": 2,
		"log": "LOG 080 // Subject 001 is awake. The deeper wards were built for subjects who learn faster.",
	},
	{
		"title": "Bridge Keepers",
		"hint": "Two pits, two bridges. The second bridge's plate is past the first pit.",
		"par": 2,
		"log": "LOG 103 // Each echo needs a path. Build the path first.",
	},
	{
		"title": "Short Fuse",
		"hint": "Both gates open only briefly, and their levers are far behind you. One echo can pull both, if its timing is right.",
		"par": 1,
		"log": "LOG 109 // Efficiency report: Subject 001 wastes nothing. Not even a second.",
	},
	{
		"title": "High and Low",
		"hint": "The door needs both plates. Up on the ledge, the same self can hold a plate and pull the gate lever.",
		"par": 2,
		"log": "LOG 114 // One echo, two jobs. The director called it impossible.",
	},
	{
		"title": "Ferry",
		"hint": "The platform carries you over the pit. Wait for it to stop before you step on or off.",
		"par": 1,
		"log": "LOG 121 // The ferries were built for cargo. We were cargo.",
	},
	{
		"title": "Cell Block",
		"hint": "The plate you need is locked in a cell. Something has to open the cell first.",
		"par": 2,
		"log": "LOG 127 // Cell 9 was mine. I remember the plate on the floor.",
	},
	{
		"title": "Overlap",
		"hint": "The last door needs all three plates held at the same moment.",
		"par": 3,
		"log": "LOG 134 // Three of me, standing still, so that one of me can move.",
	},
	{
		"title": "Far Side",
		"hint": "The gate lever is across the bridge, and the gate closes fast. Send an echo over first.",
		"par": 2,
		"log": "LOG 140 // The far side is always closer the second time.",
	},
	{
		"title": "Countdown",
		"hint": "Hold the bridge from the ledge. Pull the lever late, so the gate opens when you get there.",
		"par": 2,
		"log": "LOG 148 // Count the seconds. The echoes do.",
	},
	{
		"title": "Two Jobs",
		"hint": "One echo is enough: hold the first plate until you pass, then move to the second.",
		"par": 1,
		"log": "LOG 155 // A past self that knows the future. That is all an echo is.",
	},
	{
		"title": "Dependency",
		"hint": "Each plate unlocks the way to the next one. The last door needs two of them.",
		"par": 3,
		"log": "LOG 163 // Every self you leave behind is a promise you have to keep.",
	},
	{
		"title": "Ferry Lock",
		"hint": "The door needs a plate on each side of the pit. Ride the ferry with an echo first.",
		"par": 2,
		"log": "LOG 172 // The lower levels flood with light. Something is waking with me.",
	},
	{
		"title": "Convergence",
		"hint": "Lift, bridge, ferry, and three plates at once. Everything you have learned.",
		"par": 3,
		"log": "LOG 199 // Subject 001 is awake. Containment failing. Begin Chapter Two.",
	},
]


static func count() -> int:
	return ROOMS.size()


static func pars() -> Array[int]:
	var list: Array[int] = []
	for room in ROOMS:
		list.append(room.par)
	return list


static func build_room(index: int) -> TemporalWorld:
	var b := RoomBuilder.new()
	match index:
		0: _wake(b)
		1: _first_echo(b)
		2: _two_plates(b)
		3: _timing(b)
		4: _ascent(b)
		5: _chain(b)
		6: _three_selves(b)
		7: _awakening(b)
		8: _bridge_keepers(b)
		9: _short_fuse(b)
		10: _high_and_low(b)
		11: _ferry(b)
		12: _cell_block(b)
		13: _overlap(b)
		14: _far_side(b)
		15: _countdown(b)
		16: _two_jobs(b)
		17: _dependency(b)
		18: _ferry_lock(b)
		19: _convergence(b)
		_: push_error("No room %d" % index)
	b.world.name = "Room%d" % (index + 1)
	return b.world


static func _wake(b: RoomBuilder) -> void:
	b.shell(5, 7, -9)
	b.ledge(-5, 5, -3, -9, 1.0)
	b.spawn(0, 5)
	b.exit(0, -7, 1.0)
	b.shard(&"shard", 3.5, 1.9, -5.5)


static func _first_echo(b: RoomBuilder) -> void:
	b.shell(5, 7, -9)
	b.divider(-2, 5, 2.5)
	b.door(&"door", 2.5, -2, [&"plate"])
	b.plate(&"plate", -3, 3)
	b.spawn(0, 5.5)
	b.exit(0, -6.5)
	b.shard(&"shard", -3.5, 0.9, -6.5)


static func _two_plates(b: RoomBuilder) -> void:
	b.shell(6, 7, -9)
	b.divider(-2, 6, 0)
	b.door(&"door", 0, -2, [&"plate_a", &"plate_b"])
	b.plate(&"plate_a", -4.5, 4)
	b.plate(&"plate_b", 4.5, 4)
	b.ledge(3.5, 6, -5, -8, 1.0)
	b.spawn(0, 5.5)
	b.exit(-1, -6.5)
	b.shard(&"shard", 4.75, 1.9, -6.5)


static func _timing(b: RoomBuilder) -> void:
	b.shell(6, 8, -10)
	b.divider(-4, 6, 4.5)
	b.door(&"gate", 4.5, -4, [&"lever"])
	b.lever(&"lever", -5, 6.5, 1.5)
	b.ledge(-6, -3.5, -6, -10, 1.0)
	b.spawn(0, 6)
	b.exit(1, -8)
	b.shard(&"shard", -4.75, 1.9, -8)


static func _ascent(b: RoomBuilder) -> void:
	b.shell(6, 8, -14, false)
	b.floor_rect(-6, 6, 8, -2)
	b.floor_rect(-6, 6, -9, -14)
	b.pit_edges(6, -2, -9)
	b.bridge(&"bridge", -1.25, 1.25, -2, -9, [&"plate"])
	b.ledge(-6, -3, 8, 4, 2.5)
	b.plate(&"plate", -4.5, 6, 2.5)
	b.platform(&"lift", -2, 6, Vector2(2, 2), Vector3(0, 2.48, 0), 6.0)
	b.spawn(2, 5.5)
	b.exit(0, -12)
	b.shard(&"shard", -4.5, 3.4, 4.8)


static func _chain(b: RoomBuilder) -> void:
	b.shell(6, 8, -12)
	b.divider(0, 6, -3.5)
	b.door(&"door_a", -3.5, 0, [&"plate_a"])
	b.plate(&"plate_a", 3.5, 5)
	b.divider(-6, 6, 3.5)
	b.door(&"door_b", 3.5, -6, [&"plate_b"])
	b.plate(&"plate_b", -4, -3.5)
	b.spawn(0, 6)
	b.exit(0, -9.5)
	b.shard(&"shard", 5, 0.9, -1.5)


static func _three_selves(b: RoomBuilder) -> void:
	b.shell(6, 8, -16)
	b.divider(2, 6, -3.5)
	b.door(&"door_a", -3.5, 2, [&"plate_a"])
	b.plate(&"plate_a", 3.5, 6)
	b.divider(-4, 6, 3.5)
	b.door(&"door_b", 3.5, -4, [&"plate_b"])
	b.plate(&"plate_b", -3.5, -1)
	b.divider(-10, 6, -3.5)
	b.door(&"door_c", -3.5, -10, [&"plate_c"])
	b.plate(&"plate_c", 3.5, -7)
	b.spawn(0, 6.5)
	b.exit(0, -13.5)
	b.shard(&"shard", -5, 0.9, -7.5)


static func _awakening(b: RoomBuilder) -> void:
	b.shell(6, 8, -17, false)
	b.floor_rect(-6, 6, 8, -3)
	b.floor_rect(-6, 6, -10, -17)
	b.pit_edges(6, -3, -10)
	b.bridge(&"bridge", -1.25, 1.25, -3, -10, [&"plate"])
	b.plate(&"plate", 4.5, 6)
	b.ledge(-6, -3, 2, -3, 2.5)
	b.platform(&"lift", -2, 0, Vector2(2, 2), Vector3(0, 2.48, 0), 6.0)
	b.lever(&"lever", -4.5, -1.5, 2.0, 2.5)
	b.divider(-13.5, 6, 0)
	b.door(&"gate", 0, -13.5, [&"lever"])
	b.spawn(0, 6)
	b.exit(0, -15.5)
	b.shard(&"shard", 5, 0.9, -11.5)


## The ledge-and-lift corner used by several rooms: a 2.5 m ledge on the left, a lift beside it.
static func _ledge_with_lift(b: RoomBuilder, z0: float, z1: float, lift_z: float) -> void:
	b.ledge(-6, -3, z0, z1, 2.5)
	b.platform(&"lift", -2, lift_z, Vector2(2, 2), Vector3(0, 2.48, 0), 6.0)


## A ferry across a 7 m pit from z_near to z_near - 7: it rests at each end for about a second.
static func _ferry_pit(b: RoomBuilder, half_width: float, z_near: float) -> void:
	b.pit_edges(half_width, z_near, z_near - 7)
	b.platform(&"ferry", 0, z_near - 1, Vector2(2.5, 2), Vector3(0, 0, -5), FERRY_PERIOD)


const FERRY_PERIOD := 6.0


static func _bridge_keepers(b: RoomBuilder) -> void:
	b.shell(6, 8, -20, false)
	b.floor_rect(-6, 6, 8, -1)
	b.floor_rect(-6, 6, -6, -11)
	b.floor_rect(-6, 6, -16, -20)
	b.pit_edges(6, -1, -6)
	b.pit_edges(6, -11, -16)
	b.bridge(&"bridge_a", -1.25, 1.25, -1, -6, [&"plate_a"])
	b.bridge(&"bridge_b", 2.25, 4.75, -11, -16, [&"plate_b"])
	b.plate(&"plate_a", -4.5, 5)
	b.plate(&"plate_b", -4.5, -8.5)
	b.spawn(0, 6.5)
	b.exit(3.5, -18.5)
	b.shard(&"shard", -5, 0.9, -18.5)


static func _short_fuse(b: RoomBuilder) -> void:
	b.shell(6, 8, -16)
	b.divider(-2, 6, 3.5)
	b.door(&"gate_a", 3.5, -2, [&"lever_a"])
	b.divider(-9, 6, -3.5)
	b.door(&"gate_b", -3.5, -9, [&"lever_b"])
	b.lever(&"lever_a", -5, 6.5, 1.5)
	b.lever(&"lever_b", 5, 6.5, 1.5)
	b.spawn(0, 6)
	b.exit(0, -13.5)
	b.shard(&"shard", 5, 0.9, -5.5)


static func _high_and_low(b: RoomBuilder) -> void:
	b.shell(6, 8, -12)
	_ledge_with_lift(b, 8, 3, 5.5)
	b.plate(&"plate_b", -4.5, 5.5, 2.5)
	b.lever(&"lever", -4.5, 3.6, 2.0, 2.5)
	b.plate(&"plate_a", 4.5, 6)
	b.divider(-3, 6, 0)
	b.door(&"door", 0, -3, [&"plate_a", &"plate_b"])
	b.divider(-7.5, 6, 3.5)
	b.door(&"gate", 3.5, -7.5, [&"lever"])
	b.spawn(1.5, 5)
	b.exit(-2, -10)
	b.shard(&"shard", -5, 0.9, -5.5)


static func _ferry(b: RoomBuilder) -> void:
	b.shell(6, 8, -18, false)
	b.floor_rect(-6, 6, 8, -2)
	b.floor_rect(-6, 6, -9, -18)
	_ferry_pit(b, 6, -2)
	b.plate(&"plate", 4.5, 5)
	b.divider(-12, 6, 0)
	b.door(&"gate", 0, -12, [&"plate"])
	b.spawn(0, 6)
	b.exit(0, -16)
	b.shard(&"shard", -5, 0.9, -10.5)


static func _cell_block(b: RoomBuilder) -> void:
	b.shell(6, 8, -14)
	# A cell in the right half, opening towards the start: walls left and front, the divider behind.
	b.wall(1.3, 1.7, -0.8, -5, RoomBuilder.INNER_HEIGHT)
	b.wall(1.3, 2.5, -0.8, -1.2, RoomBuilder.INNER_HEIGHT)
	b.wall(5, 6, -0.8, -1.2, RoomBuilder.INNER_HEIGHT)
	b.door(&"cell_door", 3.75, -1, [&"plate_a"])
	b.plate(&"plate_a", -4.5, 5)
	b.plate(&"plate_b", 3.75, -3.2)
	b.divider(-5, 6, -3.5)
	b.door(&"door", -3.5, -5, [&"plate_b"])
	b.spawn(0, 6)
	b.exit(0, -12)
	b.shard(&"shard", 5.3, 0.9, -4.3)


static func _overlap(b: RoomBuilder) -> void:
	b.shell(6, 8, -16)
	_ledge_with_lift(b, 8, 3, 5.5)
	b.plate(&"plate_b", -4.5, 5.5, 2.5)
	b.plate(&"plate_a", 4.5, 6)
	b.divider(-1, 6, 3.5)
	b.door(&"door_1", 3.5, -1, [&"plate_a"])
	b.plate(&"plate_c", -4, -5)
	b.divider(-8, 6, 0)
	b.door(&"door", 0, -8, [&"plate_a", &"plate_b", &"plate_c"])
	b.spawn(1, 5)
	b.exit(0, -13.5)
	b.shard(&"shard", -5, 3.4, 3.8)


static func _far_side(b: RoomBuilder) -> void:
	b.shell(6, 8, -20, false)
	b.floor_rect(-6, 6, 8, -1)
	b.floor_rect(-6, 6, -6, -20)
	b.pit_edges(6, -1, -6)
	b.bridge(&"bridge", -1.25, 1.25, -1, -6, [&"plate"])
	b.plate(&"plate", -4.5, 5)
	b.lever(&"lever", 5, -8, 1.5)
	b.divider(-13, 6, -3.5)
	b.door(&"gate", -3.5, -13, [&"lever"])
	b.spawn(0, 6)
	b.exit(0, -18)
	b.shard(&"shard", 5, 0.9, -18.5)


static func _countdown(b: RoomBuilder) -> void:
	b.shell(6, 8, -20, false)
	b.floor_rect(-6, 6, 8, -3)
	b.floor_rect(-6, 6, -9, -20)
	b.pit_edges(6, -3, -9)
	_ledge_with_lift(b, 8, 3, 5.5)
	b.plate(&"plate", -4.5, 5.5, 2.5)
	b.bridge(&"bridge", -1.25, 1.25, -3, -9, [&"plate"])
	b.lever(&"lever", 5, 6.5, 2.5)
	b.divider(-14, 6, 3.5)
	b.door(&"gate", 3.5, -14, [&"lever"])
	b.spawn(1.5, 5)
	b.exit(0, -18)
	b.shard(&"shard", -5, 0.9, -11)


static func _two_jobs(b: RoomBuilder) -> void:
	b.shell(6, 8, -14)
	b.plate(&"plate_a", -4.5, 5.5)
	b.plate(&"plate_b", 4.5, 5.5)
	b.divider(-1, 6, 3.5)
	b.door(&"door_a", 3.5, -1, [&"plate_a"])
	b.divider(-7, 6, -3.5)
	b.door(&"door_b", -3.5, -7, [&"plate_b"])
	b.spawn(0, 6)
	b.exit(0, -11.5)
	b.shard(&"shard", 5, 0.9, -4)


static func _dependency(b: RoomBuilder) -> void:
	b.shell(6, 8, -20)
	b.plate(&"plate_a", 4.5, 6)
	b.divider(2, 6, -3.5)
	b.door(&"door_1", -3.5, 2, [&"plate_a"])
	b.plate(&"plate_b", 4, -1)
	b.divider(-4, 6, 3.5)
	b.door(&"door_2", 3.5, -4, [&"plate_a", &"plate_b"])
	b.plate(&"plate_c", -4, -7.5)
	b.divider(-11, 6, 0)
	b.door(&"door_3", 0, -11, [&"plate_b", &"plate_c"])
	b.spawn(0, 6.5)
	b.exit(0, -17)
	b.shard(&"shard", -5, 0.9, -15)


static func _ferry_lock(b: RoomBuilder) -> void:
	b.shell(6, 8, -20, false)
	b.floor_rect(-6, 6, 8, -2)
	b.floor_rect(-6, 6, -9, -20)
	_ferry_pit(b, 6, -2)
	b.plate(&"plate_a", 4.5, 5)
	b.plate(&"plate_b", -4.5, -11)
	b.divider(-14, 6, 3.5)
	b.door(&"door", 3.5, -14, [&"plate_a", &"plate_b"])
	b.spawn(0, 6)
	b.exit(0, -18)
	b.shard(&"shard", -5, 0.9, -18)


static func _convergence(b: RoomBuilder) -> void:
	b.shell(6, 8, -28, false)
	b.floor_rect(-6, 6, 8, -2)
	b.floor_rect(-6, 6, -7, -13)
	b.floor_rect(-6, 6, -20, -28)
	b.pit_edges(6, -2, -7)
	_ledge_with_lift(b, 8, 3, 5.5)
	b.plate(&"plate_hi", -4.5, 5.5, 2.5)
	b.bridge(&"bridge", -1.25, 1.25, -2, -7, [&"plate_hi"])
	b.plate(&"plate_mid", -4.5, -10)
	_ferry_pit(b, 6, -13)
	b.plate(&"plate_far", -4.5, -21.5)
	b.divider(-23, 6, 0)
	b.door(&"gate", 0, -23, [&"plate_mid", &"plate_far"])
	b.spawn(1.5, 5)
	b.exit(0, -26)
	b.shard(&"shard", 5, 0.9, -10)
