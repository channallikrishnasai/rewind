class_name Awakening
extends RefCounted
## Chapter 1, "Awakening": 8 rooms, each teaching one idea and then combining them.
## Every door's plate/lever is far enough away that you can't make it alone in time,
## so the intended number of echoes ("par") is really needed.

const ROOMS: Array[Dictionary] = [
	{
		"title": "Wake",
		"hint": "Move with WASD (or the left stick). Jump with Space. Walk into the light.",
		"par": 0,
		"log": "LOG 001 // Subject 001 revived. Memory: none. Temporal resonance: off the scale.",
	},
	{
		"title": "First Echo",
		"hint": "The door only stays open while the plate is held. Record (R), stand on the plate, then Rewind (Q). Your echo will hold it for you.",
		"par": 1,
		"log": "LOG 014 // The echoes are not recordings. They are you, a few seconds ago.",
	},
	{
		"title": "Two Plates",
		"hint": "This door needs both plates held at once. You can keep up to 3 echoes. Clear them with Backspace if you get stuck.",
		"par": 2,
		"log": "LOG 027 // Director's note: never let the subject hold more than three. The facility can't.",
	},
	{
		"title": "Timing",
		"hint": "Pull levers with E. This one opens the gate only for a moment. Let an echo pull it while you wait by the gate.",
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
		"log": "LOG 099 // Subject 001 is awake. Containment failing. Begin Chapter Two.",
	},
]


static func count() -> int:
	return ROOMS.size()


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
