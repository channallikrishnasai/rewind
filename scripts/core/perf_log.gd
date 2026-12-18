class_name PerfLog
extends Node
## Debug builds on phones only: every 2 s, prints where the frame time goes (adb logcat -s godot).
## The scripts' CPU time, physics time, and the 3D render's CPU and GPU time.

var _elapsed := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 2.0:
		return
	_elapsed = 0.0
	var rid := get_viewport().get_viewport_rid()
	print("PERF fps %d | process %.1f ms | physics %.1f ms | render cpu %.1f ms gpu %.1f ms | draws %d objects %d scale %.2f" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(rid),
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		get_viewport().scaling_3d_scale])
