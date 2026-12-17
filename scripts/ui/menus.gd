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
	var chapter := UIKit.label("CHAPTER 1  //  AWAKENING", 18, Palette.ECHO_BLUE)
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
	var tagline := UIKit.label("You can't change the past.\nYou can only play with it.", 22, Color(Palette.WHITE, 0.75))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(tagline)
	column.add_child(_gap(18))
	var next := Progress.first_unfinished(Awakening.count())
	var any_cleared := Progress.is_cleared(0)
	column.add_child(UIKit.button("Continue" if any_cleared else "Start", func() -> void: game.start_room(next)))
	column.add_child(UIKit.button("Rooms", func() -> void: game.show_rooms()))
	column.add_child(UIKit.button("Settings", func() -> void: game.show_settings()))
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
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for i in Awakening.count():
		var info: Dictionary = Awakening.ROOMS[i]
		var status := "locked"
		if Progress.is_cleared(i):
			status = "cleared  //  best %d echo%s" % [Progress.best_echoes(i), "" if Progress.best_echoes(i) == 1 else "es"]
			if Progress.has_shard(i):
				status += "  //  memory"
		elif Progress.is_unlocked(i):
			status = "not cleared"
		var room := i
		var b := UIKit.button("%d. %s\n%s" % [i + 1, info.title, status], func() -> void: game.start_room(room), 440)
		b.add_theme_font_size_override("font_size", 20)
		b.disabled = not Progress.is_unlocked(i)
		grid.add_child(b)
	column.add_child(UIKit.button("Back", func() -> void: game.go_back()))
	return parts[0]


static func settings(game: Game) -> Control:
	var parts := UIKit.screen(0.85)
	var column := parts[1]
	column.add_child(UIKit.label("SETTINGS", 40, Palette.CYAN))
	column.add_child(_cycle_button("Camera", ["Fixed", "Orbit"], Settings.get_camera_mode(),
			func(index: int) -> void: game.camera.set_mode(index as GameCamera.Mode)))
	column.add_child(_cycle_button("Quality", ["High", "Low"], 1 if Settings.get_value("quality", "high") == "low" else 0,
			func(index: int) -> void:
				Settings.set_value("quality", "low" if index == 1 else "high")
				game.apply_settings()))
	var touch_modes := ["auto", "on", "off"]
	column.add_child(_cycle_button("Touch controls", ["Auto", "On", "Off"], touch_modes.find(Settings.get_value("touch", "auto")),
			func(index: int) -> void:
				Settings.set_value("touch", touch_modes[index])
				game.apply_settings()))
	column.add_child(_cycle_button("Vibration", ["On", "Off"], 1 if Settings.get_value("vibration", "on") == "off" else 0,
			func(index: int) -> void: Settings.set_value("vibration", "off" if index == 1 else "on")))
	column.add_child(UIKit.label("Quality Low = no glow or shadows, lower resolution, 30 FPS cap.", 16, Palette.DIM))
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
	column.add_child(UIKit.label("%d. %s" % [room + 1, info.title], 26))
	var result := "Echoes used: %d   (par %d)" % [echoes_used, par]
	if echoes_used <= par:
		result += "   PERFECT"
	column.add_child(UIKit.label(result, 22, Palette.ECHO_BLUE))
	var log_text := UIKit.label(info.log if shard else "A memory fragment is still hidden in this room.", 20,
			Palette.VIOLET if shard else Palette.DIM)
	log_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_text.custom_minimum_size = Vector2(620, 0)
	column.add_child(log_text)
	if last:
		column.add_child(UIKit.label("Thanks for playing Chapter 1.", 20))
	column.add_child(_gap(10))
	if not last:
		column.add_child(UIKit.button("Next room", func() -> void: game.start_room(room + 1)))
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
