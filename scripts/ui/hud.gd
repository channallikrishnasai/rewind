extends Label
## Debug HUD: FPS and current camera mode.

@export var camera: GameCamera


func _process(_delta: float) -> void:
	var mode_name := "Fixed" if camera and camera.mode == GameCamera.Mode.FIXED else "Orbit"
	text = "FPS %d\nCamera: %s  (C to switch%s)" % [
		Engine.get_frames_per_second(), mode_name,
		", hold right mouse to look" if mode_name == "Orbit" else "",
	]
