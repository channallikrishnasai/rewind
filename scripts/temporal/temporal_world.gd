class_name TemporalWorld
extends Node3D
## Root node of one room. Owns the room clock and the record / rewind loop.
##
## One physics frame = one tick, always in this order (the fixed order is what makes replays exact):
##   1. tick += 1
##   2. move every echo to its frame for this tick and collect its events for this tick
##   3. stamp queued live actions (interact) with this tick, record them, apply all events
##   4. update interactables: plates/levers first, then the doors that read them
##   5. the live player moves (Player runs after the room in the same physics frame)
##   6. if recording: store where the player ended up as this tick's frame (_RecordSampler)
## Sampling after the move keeps an echo's feet exactly on a moving lift.
##
## Rewind = back to tick 0. The room is a pure function of
## (start state + echo recordings + live player), so every replay matches its recording.

signal room_completed(echoes_used: int, shard_found: bool)
## A rewind or clear just happened (not a fall or the start of a take): for the rewind effect.
signal rewound
signal world_reset
signal recording_changed(recording: bool)
signal message(text: String)

enum State { PLAYING, RECORDING, COMPLETE }

const TICKS_PER_SECOND := 60
const MAX_RECORD_TICKS := 20 * TICKS_PER_SECOND
## Shorter takes are treated as accidental taps and dropped.
const MIN_RECORD_TICKS := 15
const KILL_HEIGHT := -1.5
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

@export var max_echoes := 3
@export var spawn_position := Vector3.ZERO
@export var spawn_yaw := 0.0
@export var camera_yaw_degrees := 0.0
## What the fixed camera frames: the room's middle and its longest side, in metres.
@export var view_center := Vector3.ZERO
@export var view_length := 16.0

var tick := 0
## The tick the last rewind() came from (the rewind cinematic plays echoes back from here).
var rewound_from := 0
var state := State.PLAYING
var player: Player
var echo_manager: EchoManager
var recorder := TimelineRecorder.new()
## Set-up problems found in _ready (missing exit, duplicate IDs, unknown door sources).
var errors := PackedStringArray()

var _interactables: Array[TemporalInteractable] = []
var _by_id: Dictionary = {}
var _levers: Array[Lever] = []
var _shards: Array[MemoryShard] = []
var _exits: Array[ExitZone] = []
var _queued: Array[TimelineEvent] = []


func _ready() -> void:
	process_physics_priority = -10  # tick the room before the player moves
	echo_manager = EchoManager.new()
	echo_manager.name = "Echoes"
	echo_manager.max_echoes = max_echoes
	add_child(echo_manager)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	var sampler := _RecordSampler.new()
	sampler.world = self
	add_child(sampler)
	_collect(self)
	_validate()
	_interactables.sort_custom(func(a: TemporalInteractable, b: TemporalInteractable) -> bool:
		return a.tick_priority() < b.tick_priority())
	reset_world()


func _physics_process(_delta: float) -> void:
	if state == State.COMPLETE:
		return
	if player.global_position.y < KILL_HEIGHT:
		_on_player_fell()
		return
	_step()


func _step() -> void:
	tick += 1
	if state == State.RECORDING and recorder.frame_count() > MAX_RECORD_TICKS:
		message.emit("Recording limit reached")
		rewind()
		return
	var events := echo_manager.show_tick(tick)
	for event in _queued:
		event.tick = tick
		events.append(event)
		player.model.interact()  # same tick an echo will replay it, so the bodies match
		if state == State.RECORDING:
			recorder.record_event(event)
	_queued.clear()
	for event in events:
		var target := get_interactable(event.target_id)
		if target:
			target.apply_event(event)
	for interactable in _interactables:
		interactable.temporal_tick(self, tick)
	for exit in _exits:
		if exit.contains(player.global_position):
			_complete()
			return


# --- player actions ---

## Start a new take: the room resets to tick 0 and the player's moves are recorded.
func start_recording() -> bool:
	if state != State.PLAYING:
		return false
	if not echo_manager.can_add():
		message.emit("Echo limit reached (%d). Clear echoes to try again." % max_echoes)
		Sfx.play(&"error")
		return false
	reset_world()
	recorder.start()
	recorder.record_frame(player.global_position, player.rotation.y)  # frame 0 = spawn
	_set_state(State.RECORDING)
	Sfx.play(&"record")
	return true


## End the take (it becomes an echo) or, when not recording, just replay the room from tick 0.
func rewind() -> void:
	if state == State.COMPLETE:
		return
	if state == State.RECORDING:
		var data := recorder.finish()
		_set_state(State.PLAYING)
		if data.frame_count() >= MIN_RECORD_TICKS:
			var echo := echo_manager.add(data)
			if echo:
				echo.materialize()
		else:
			message.emit("Too short to keep")
	Sfx.play(&"rewind")
	rewound_from = tick
	reset_world()
	rewound.emit()


## Drop every echo and any take in progress.
func reset_room() -> void:
	if state == State.COMPLETE:
		return
	_cancel_recording()
	echo_manager.clear()
	rewound_from = 0
	Sfx.play(&"rewind", 0.8)
	reset_world()
	rewound.emit()


## Pull the lever in reach, if any. Applied on the next tick, the same way a replay applies it.
func request_interact() -> bool:
	if state == State.COMPLETE:
		return false
	var lever := interact_target()
	if lever == null:
		return false
	_queued.append(TimelineEvent.new(0, TimelineEvent.Type.INTERACT, lever.temporal_id))
	return true


func interact_target() -> Lever:
	var best: Lever = null
	var best_distance := Lever.INTERACT_RADIUS
	for lever in _levers:
		var offset := lever.global_position - player.global_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance <= best_distance and absf(offset.y) < 1.2:
			best = lever
			best_distance = distance
	return best


# --- queries ---

func get_interactable(id: StringName) -> TemporalInteractable:
	return _by_id.get(id) as TemporalInteractable


## Everyone who can stand on a plate: echoes and the live player.
func actor_positions() -> PackedVector3Array:
	var positions := echo_manager.actor_positions()
	positions.append(player.global_position)
	return positions


func shard_found() -> bool:
	for shard in _shards:
		if shard.collected:
			return true
	return false


func record_progress() -> float:
	return float(recorder.frame_count()) / MAX_RECORD_TICKS


# --- internals ---

func reset_world() -> void:
	tick = 0
	_queued.clear()
	player.global_position = spawn_position
	player.rotation = Vector3(0, spawn_yaw, 0)
	player.velocity = Vector3.ZERO
	if player.model:
		player.model.reset()  # tick 0: the player and every echo start from the same pose
	for interactable in _interactables:
		interactable.reset_state()
	echo_manager.show_tick(0)
	world_reset.emit()


func _on_player_fell() -> void:
	if state == State.RECORDING:
		message.emit("You fell. That take is lost; your echoes are safe.")
	_cancel_recording()
	Sfx.play(&"error")
	reset_world()


func _complete() -> void:
	recorder.cancel()
	_set_state(State.COMPLETE)
	player.controls_enabled = false
	Sfx.play(&"complete")
	room_completed.emit(echo_manager.count(), shard_found())


func _cancel_recording() -> void:
	if state == State.RECORDING:
		recorder.cancel()
		_set_state(State.PLAYING)


func _set_state(new_state: State) -> void:
	var was_recording := state == State.RECORDING
	state = new_state
	if was_recording != (state == State.RECORDING):
		recording_changed.emit(state == State.RECORDING)


func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is TemporalInteractable:
			var interactable := child as TemporalInteractable
			if interactable.temporal_id == &"":
				interactable.temporal_id = StringName(str(get_path_to(interactable)))
			if _by_id.has(interactable.temporal_id):
				errors.append("duplicate temporal_id '%s'" % interactable.temporal_id)
			_by_id[interactable.temporal_id] = interactable
			_interactables.append(interactable)
			if interactable is Lever:
				_levers.append(interactable)
			elif interactable is MemoryShard:
				_shards.append(interactable)
		elif child is ExitZone:
			_exits.append(child)
		_collect(child)


func _validate() -> void:
	if _exits.is_empty():
		errors.append("room has no exit")
	for interactable in _interactables:
		if interactable is Door:
			for id in (interactable as Door).sources:
				if not _by_id.has(id):
					errors.append("door '%s' wired to unknown source '%s'" % [interactable.temporal_id, id])
	for error in errors:
		push_error("Room %s: %s" % [name, error])


## Runs after the player in every physics frame and stores this tick's frame of the take.
class _RecordSampler extends Node:
	var world: TemporalWorld

	func _ready() -> void:
		process_physics_priority = 100

	func _physics_process(_delta: float) -> void:
		if world.state == State.RECORDING and world.tick > 0 and world.recorder.frame_count() == world.tick:
			world.recorder.record_frame(world.player.global_position, world.player.rotation.y, world.player.is_on_floor())
