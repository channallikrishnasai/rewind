class_name Haptics
extends RefCounted
## Short phone vibrations for record, rewind and room clear. Off on desktop or when
## turned off in Settings. Android needs the VIBRATE permission (set in the export preset).


static func buzz(milliseconds: int) -> void:
	if OS.has_feature("mobile") and Settings.get_value("vibration", "on") == "on":
		Input.vibrate_handheld(milliseconds)
