class_name PlayGames
extends Node
## Google Play Games leaderboard, through the godot-play-game-services plugin (addons/).
## Does nothing off Android, or until LEADERBOARD_ID is filled in from the Play Console.

## Play Console > Play Games Services > Leaderboards > "Chapter 1 score" > ID.
const LEADERBOARD_ID := ""

var signed_in := false
var _android: Object


func _ready() -> void:
	var service := get_node_or_null("/root/GodotPlayGameServices")
	if LEADERBOARD_ID == "" or service == null or not OS.has_feature("android"):
		return
	if service.initialize() != 0:  # PLUGIN_NOT_FOUND: an export without the plugin
		return
	_android = service.android_plugin
	_android.userAuthenticated.connect(func(ok: bool) -> void: signed_in = ok)
	_android.isAuthenticated()  # Play Games signs in silently at start-up when it can


func available() -> bool:
	return _android != null


## Sends the chapter score; Play Games keeps each player's best.
func submit(score: int) -> void:
	if _android and signed_in and score > 0:
		_android.submitScore(LEADERBOARD_ID, score)


## Opens Play Games' own leaderboard screen (signs in first if needed).
func show_board() -> void:
	if not _android:
		return
	if not signed_in:
		_android.signIn()
	_android.showLeaderboard(LEADERBOARD_ID)
