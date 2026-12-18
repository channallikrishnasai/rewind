class_name Menus
extends RefCounted
## Builds each menu screen. Screens only call back into Game; they hold no state of their own.


static func main_menu(game: Game) -> Control:
	# Left panel over the live 3D backdrop: a navy fade so text stays readable.
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIKit.theme()
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 760
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(Palette.NAVY_DEEP, 0.92), Color(Palette.NAVY_DEEP, 0.0)])
	var fade_texture := GradientTexture2D.new()
	fade_texture.gradient = fade
	fade_texture.width = 256
	fade_texture.height = 4
	shade.texture = fade_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 620
	margin.add_theme_constant_override("margin_left", 80)
	root.add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var chapter := UIKit.label("AETERNUM FACILITY  //  2149", 18, Palette.ECHO_BLUE)
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(chapter)
	var title := UIKit.label("REWIND", 104, Palette.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(Palette.CYAN, 0.35))
	column.add_child(title)
	var bar := ColorRect.new()
	bar.color = Palette.CYAN
	bar.custom_minimum_size = Vector2(120, 4)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(bar)
	var tagline := UIKit.label("YOU CAN'T CHANGE THE PAST.\nYOU CAN ONLY PLAY WITH IT.", 20, Color(Palette.WHITE, 0.75))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(tagline)
	column.add_child(_gap(18))
	var next := Progress.first_unfinished(Awakening.count())
	var any_cleared := Progress.is_cleared(0)
	column.add_child(UIKit.button("Continue" if any_cleared else "Start", func() -> void: game.start_room(next)))
	column.add_child(UIKit.button("Rooms", func() -> void: game.show_rooms()))
	column.add_child(UIKit.button("Leaderboard", func() -> void: game.show_leaderboard()))
	column.add_child(UIKit.button("Settings", func() -> void: game.show_settings()))
	column.add_child(UIKit.button("Credits", func() -> void: game.show_credits()))
	if OS.has_feature("pc"):
		column.add_child(UIKit.button("Quit", func() -> void: game.get_tree().quit()))
	for b in column.get_children():
		if b is Button:
			(b as Button).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			(b as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	return root


static func rooms(game: Game) -> Control:
	var parts := UIKit.screen(0.85)
	var column := parts[1]
	column.add_child(UIKit.label("CHAPTER 1  //  AWAKENING", 34, Palette.CYAN))
	var grid := GridContainer.new()
	grid.columns = 4  # 20 rooms: 4 x 5 fits a landscape phone without scrolling
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for i in Awakening.count():
		var info: Dictionary = Awakening.ROOMS[i]
		var status := "locked"
		if Progress.is_cleared(i):
			status = "best %d echo%s" % [Progress.best_echoes(i), "" if Progress.best_echoes(i) == 1 else "es"]
			if Progress.has_shard(i):
				status += "  +  memory"
		elif Progress.is_unlocked(i):
			status = "not cleared"
		var room := i
		var b := UIKit.button("%d. %s\n%s" % [i + 1, info.title, status], func() -> void: game.start_room(room), 280)
		b.add_theme_font_size_override("font_size", 17)
		b.disabled = not Progress.is_unlocked(i)
		grid.add_child(b)
	column.add_child(UIKit.button("Back", func() -> void: game.go_back()))
	return parts[0]


static func settings(game: Game) -> Control:
	var parts := UIKit.screen(0.85)
	var column := parts[1]
	column.add_child(UIKit.label("SETTINGS", 40, Palette.CYAN))
	column.add_child(_username_field())  # at the top: the phone keyboard covers the lower half
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	# Left column: graphics and controls. Right column: audio and feel.
	grid.add_child(_cycle_button("Graphics", ["High", "Low"], 1 if Settings.get_value("quality", "high") == "low" else 0,
			func(index: int) -> void:
				Settings.set_value("quality", "low" if index == 1 else "high")
				game.apply_settings()))
	grid.add_child(_slider("Effects volume", "effects_volume", 0.8, func(_v: float) -> void: Sfx.apply_volumes()))
	grid.add_child(_cycle_button("Camera", ["Fixed", "Orbit"], Settings.get_camera_mode(),
			func(index: int) -> void: game.camera.set_mode(index as GameCamera.Mode)))
	grid.add_child(_slider("Ambience volume", "ambience_volume", 0.8, func(_v: float) -> void: Sfx.apply_volumes()))
	var touch_modes := ["auto", "on", "off"]
	grid.add_child(_cycle_button("Touch controls", ["Auto", "On", "Off"], touch_modes.find(Settings.get_value("touch", "auto")),
			func(index: int) -> void:
				Settings.set_value("touch", touch_modes[index])
				game.apply_settings()))
	grid.add_child(_slider("Camera sensitivity", "sensitivity", 1.0, func(_v: float) -> void: game.camera.apply_sensitivity(), 0.4, 2.0))
	grid.add_child(_cycle_button("Vibration", ["On", "Off"], 1 if Settings.get_value("vibration", "on") == "off" else 0,
			func(index: int) -> void: Settings.set_value("vibration", "off" if index == 1 else "on")))
	grid.add_child(_cycle_button("Screen shake", ["On", "Off"], 1 if Settings.get_value("shake", "on") == "off" else 0,
			func(index: int) -> void: Settings.set_value("shake", "off" if index == 1 else "on")))
	column.add_child(UIKit.label("Graphics Low = no glow, shadows or fog, lower resolution, 30 FPS cap.", 16, Palette.DIM))
	column.add_child(UIKit.button("Back", func() -> void: game.go_back()))
	return parts[0]


## Labelled slider stored in Settings under `key`.
static func _slider(title: String, key: String, default: float, on_change: Callable, low := 0.0, high := 1.0) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 60)
	box.add_theme_constant_override("separation", 2)
	var label := UIKit.label(title, 18, Color(Palette.WHITE, 0.85))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = float(Settings.get_value(key, default))
	slider.custom_minimum_size = Vector2(400, 32)
	slider.value_changed.connect(func(v: float) -> void:
		Settings.set_value(key, v)
		on_change.call(v))
	box.add_child(slider)
	return box


static func _username_field() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(UIKit.label("Username", 18, Color(Palette.WHITE, 0.85)))
	var field := LineEdit.new()
	field.text = String(Settings.get_value("username", ""))
	field.placeholder_text = "Player"
	field.max_length = 16
	field.custom_minimum_size = Vector2(320, 48)
	field.add_theme_font_size_override("font_size", 20)
	field.text_changed.connect(func(text: String) -> void:
		var clean := Settings.clean_username(text)
		if clean != text.strip_edges():
			var caret := field.caret_column
			field.text = clean
			field.caret_column = mini(caret, clean.length()))
	# Saved once typing is done (Enter, tapping away, leaving Settings), not on every key.
	var save := func(_text := "") -> void: Settings.set_value("username", Settings.clean_username(field.text))
	field.text_submitted.connect(save)
	field.focus_exited.connect(save)
	field.tree_exiting.connect(save)
	row.add_child(field)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var note := UIKit.label("Shown on your Score screen. Google Play Games uses your Play Games name.", 14, Color(Palette.WHITE, 0.55))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	return box


static func leaderboard(game: Game) -> Control:
	var parts := UIKit.screen(0.85)
	var column := parts[1]
	column.add_child(UIKit.label("LEADERBOARD", 40, Palette.CYAN))
	var player_name := String(Settings.get_value("username", ""))
	var cleared := 0
	var perfect := 0
	var memories := 0
	var pars := Awakening.pars()
	for room in pars.size():
		if Progress.is_cleared(room):
			cleared += 1
			perfect += 1 if Progress.best_echoes(room) <= pars[room] else 0
			memories += 1 if Progress.has_shard(room) else 0
	column.add_child(UIKit.label(player_name if player_name != "" else "Player (set a username in Settings)", 26))
	column.add_child(UIKit.label("SCORE  %d" % Progress.score(pars), 44, Palette.ECHO_BLUE))
	column.add_child(UIKit.label("Rooms %d / %d   //   At par %d   //   Memories %d" % [cleared, pars.size(), perfect, memories], 20, Color(Palette.WHITE, 0.85)))
	column.add_child(UIKit.label("100 per room, +50 at or under par, +25 per memory.", 16, Palette.DIM))
	if game.play_games.available():
		column.add_child(UIKit.button("Global ranking (Google Play Games)", func() -> void:
			game.play_games.submit(Progress.score(pars))
			game.play_games.show_board(), 480))
	else:
		column.add_child(UIKit.label("Global ranking: Google Play Games, on the Play Store version.", 16, Palette.DIM))
	column.add_child(UIKit.button("Back", func() -> void: game.go_back()))
	return parts[0]


static func credits(game: Game) -> Control:
	var parts := UIKit.screen(0.85)
	var column := parts[1]
	column.add_child(UIKit.label("CREDITS", 40, Palette.CYAN))
	for line: String in [
		"REWIND  //  Chapter 1: Awakening",
		"Design and development: channallikrishnasai",
		"Built with Godot Engine 4.8 (godotengine.org, MIT licence)",
		"All models, effects and sounds are generated in code for this game",
	]:
		column.add_child(UIKit.label(line, 20, Color(Palette.WHITE, 0.85)))
	column.add_child(_gap(12))
	column.add_child(UIKit.button("Back", func() -> void: game.go_back()))
	return parts[0]


static func pause(game: Game) -> Control:
	var parts := UIKit.screen(0.7)
	var column := parts[1]
	column.add_child(UIKit.label("PAUSED", 40, Palette.CYAN))
	column.add_child(UIKit.button("Resume", func() -> void: game.resume()))
	column.add_child(UIKit.button("Clear echoes and restart room", func() -> void:
		game.resume()
		game.world.reset_room()))
	column.add_child(UIKit.button("Settings", func() -> void: game.show_settings()))
	column.add_child(UIKit.button("Rooms", func() -> void: game.show_rooms()))
	column.add_child(UIKit.button("Main menu", func() -> void: game.show_main_menu()))
	return parts[0]


static func complete(game: Game, room: int, echoes_used: int, shard: bool) -> Control:
	var info: Dictionary = Awakening.ROOMS[room]
	var par: int = info.par
	var last := room == Awakening.count() - 1
	var parts := UIKit.screen(0.8)
	var column := parts[1]
	column.add_child(UIKit.label("CHAPTER COMPLETE" if last else "ROOM CLEAR", 44, Palette.CYAN))
	column.add_child(UIKit.label("%d. %s" % [room + 1, String(info.title).to_upper()], 24))
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 36)
	for pair: Array in [["ECHOES USED", str(echoes_used)], ["PAR", str(par)],
			["RATING", "PERFECT" if echoes_used <= par else "CLEARED"], ["MEMORY", "FOUND" if shard else "MISSING"]]:
		var cell := VBoxContainer.new()
		cell.add_child(UIKit.label(pair[0], 14, Palette.DIM))
		var value_color := Palette.ECHO_BLUE
		if pair[0] == "MEMORY":
			value_color = Palette.VIOLET if shard else Palette.DIM
		cell.add_child(UIKit.label(pair[1], 26, value_color))
		stats.add_child(cell)
	column.add_child(stats)
	# Memory fragment panel.
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.2, 0.85) if shard else Color(0.04, 0.05, 0.1, 0.7)
	style.border_color = Palette.VIOLET if shard else Palette.DIM.darkened(0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	var memory := VBoxContainer.new()
	panel.add_child(memory)
	memory.add_child(UIKit.label("MEMORY FRAGMENT RECOVERED" if shard else "MEMORY FRAGMENT NOT FOUND", 18,
			Palette.VIOLET if shard else Palette.DIM))
	var log_text := UIKit.label(info.log if shard else "A violet fragment is still hidden somewhere in this room.", 20,
			Palette.WHITE if shard else Palette.DIM)
	log_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_text.custom_minimum_size = Vector2(620, 0)
	memory.add_child(log_text)
	column.add_child(panel)
	if last:
		column.add_child(UIKit.label("Thanks for playing Chapter 1.", 20))
	column.add_child(_gap(10))
	if not last:
		column.add_child(UIKit.button("Continue", func() -> void: game.start_room(room + 1)))
	column.add_child(UIKit.button("Retry", func() -> void: game.start_room(room)))
	column.add_child(UIKit.button("Rooms", func() -> void: game.show_rooms()))
	return parts[0]


static func _cycle_button(title: String, options: Array, start: int, on_change: Callable) -> Button:
	var state := {"index": maxi(start, 0)}
	var b := Button.new()
	b.custom_minimum_size = Vector2(420, 60)
	b.text = "%s: %s" % [title, options[state.index]]
	b.pressed.connect(func() -> void:
		Sfx.play(&"click")
		state.index = (state.index + 1) % options.size()
		b.text = "%s: %s" % [title, options[state.index]]
		on_change.call(state.index))
	return b


static func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c
