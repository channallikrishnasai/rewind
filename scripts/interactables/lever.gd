class_name Lever
extends TemporalInteractable
## Toggled by INTERACT events (from the live player or replayed by an echo).
## timed_seconds > 0 makes it a timed lever: it switches itself off that long after a pull.
## Reset rule: back to start_on. Its timer is measured from the event's tick, so a
## replayed pull and the original pull behave identically.

const INTERACT_RADIUS := 1.6

@export var timed_seconds := 0.0
@export var start_on := false

var on := false
var _on_tick := 0
var _pivot: Node3D
var _handle_material: StandardMaterial3D
var _timer_bar: MeshInstance3D


func _ready() -> void:
	add_child(Palette.box_mesh(Vector3(0.7, 0.3, 0.5), Palette.mat(Palette.WALL), Vector3(0, 0.15, 0)))
	_pivot = Node3D.new()
	_pivot.position.y = 0.3
	add_child(_pivot)
	_handle_material = Palette.unique(Palette.DIM)
	_pivot.add_child(Palette.box_mesh(Vector3(0.14, 0.8, 0.14), _handle_material, Vector3(0, 0.4, 0)))
	_pivot.add_child(Palette.box_mesh(Vector3(0.28, 0.2, 0.28), _handle_material, Vector3(0, 0.8, 0)))
	if timed_seconds > 0.0:
		_timer_bar = Palette.box_mesh(Vector3(0.8, 0.06, 0.08), Palette.mat(Palette.DANGER, 2.0), Vector3(0, 0.33, 0.3))
		add_child(_timer_bar)
	_show()


func reset_state() -> void:
	on = start_on
	_on_tick = 0
	_show()


func apply_event(event: TimelineEvent) -> void:
	if event.type != TimelineEvent.Type.INTERACT:
		return
	if timed_seconds > 0.0:
		on = true  # pulling a timed lever again restarts its timer
		_on_tick = event.tick
	else:
		on = not on
	Sfx.play(&"lever")
	_show()


func temporal_tick(_world: TemporalWorld, tick: int) -> void:
	if timed_seconds <= 0.0 or not on:
		return
	var length := int(timed_seconds * TemporalWorld.TICKS_PER_SECOND)
	var left := length - (tick - _on_tick)
	if left <= 0:
		on = false
		Sfx.play(&"plate_off")
		_show()
	elif _timer_bar:
		_timer_bar.scale.x = float(left) / length


func is_active() -> bool:
	return on


func _show() -> void:
	Palette.set_lit(_handle_material, on)
	_pivot.rotation.x = -0.6 if on else 0.6
	if _timer_bar:
		_timer_bar.visible = on
		_timer_bar.scale.x = 1.0
