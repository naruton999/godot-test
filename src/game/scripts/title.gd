extends Control
## Title screen.

var _time := 0.0
var _started := false
var _stars: Array = []
var _towers: Array = []
var _press: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	_build_backdrop()
	_build_ui()
	AudioManager.play_bgm("title")
	queue_redraw()


func _build_backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	for i in 120:
		_stars.append({
			"x": rng.randf_range(0.0, 960.0),
			"y": rng.randf_range(0.0, 380.0),
			"size": rng.randf_range(0.5, 2.1),
			"phase": rng.randf_range(0.0, TAU),
			"drift": rng.randf_range(2.0, 10.0),
		})
	for i in 22:
		_towers.append({
			"x": rng.randf_range(-40.0, 1000.0),
			"w": rng.randf_range(34.0, 96.0),
			"h": rng.randf_range(50.0, 170.0),
		})


func _build_ui() -> void:
	var title := _label("STARSWEEP", 86, Vector2(0, 92), Vector2(960, 100), Color(1.0, 0.4, 0.78), HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 10)
	_label("STARDUST SALVAGE  //  SECTOR 7", 18, Vector2(0, 214), Vector2(960, 30), Color(0.55, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_press = _label("PRESS ENTER", 26, Vector2(0, 318), Vector2(960, 40), Color(1.0, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_label("ARROWS / A D   MOVE        SPACE / Z   JUMP        X / J   SHOOT        M   MUTE", 15, Vector2(0, 430), Vector2(960, 26), Color(0.7, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	_label("BEST  %06d" % GameState.best_score, 18, Vector2(0, 468), Vector2(960, 28), Color(1.0, 0.8, 0.4), HORIZONTAL_ALIGNMENT_CENTER)
	_label("ESC   QUIT", 13, Vector2(0, 506), Vector2(940, 22), Color(0.45, 0.5, 0.62), HORIZONTAL_ALIGNMENT_RIGHT)


func _label(text: String, font_size: int, pos: Vector2, box: Vector2, color: Color, align: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.0, 0.03, 0.95))
	label.add_theme_constant_override("outline_size", max(3, int(font_size / 6.0)))
	add_child(label)
	return label


func _process(delta: float) -> void:
	_time += delta
	if _press != null:
		_press.modulate.a = 0.45 + 0.55 * absf(sin(_time * 2.4))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event.is_action_pressed("confirm"):
		_started = true
		AudioManager.play_sfx("menu")
		GameState.start_new_game()
	elif event.is_action_pressed("pause"):
		get_tree().quit()


func _draw() -> void:
	for i in 16:
		var t := float(i) / 15.0
		var color := Color(0.015, 0.01, 0.05).lerp(Color(0.22, 0.04, 0.26), t)
		draw_rect(Rect2(0, i * 540.0 / 16.0, 960, 540.0 / 16.0 + 1.0), color)

	draw_circle(Vector2(480, 300), 250.0, Color(1.0, 0.3, 0.7, 0.05))
	draw_arc(Vector2(480, 160), 235.0, 0.0, TAU, 64, Color(1.0, 0.35, 0.72, 0.18), 2.0)
	draw_arc(Vector2(480, 160), 205.0, _time * 0.15, _time * 0.15 + PI * 1.4, 48, Color(0.4, 0.95, 1.0, 0.35), 2.0)
	draw_arc(Vector2(480, 160), 255.0, -_time * 0.1, -_time * 0.1 + PI * 1.1, 48, Color(1.0, 0.35, 0.72, 0.25), 2.0)

	for star in _stars:
		var sx := fposmod(star.x - _time * star.drift, 960.0)
		var twinkle := 0.5 + 0.5 * sin(_time * 2.0 + star.phase)
		draw_circle(Vector2(sx, star.y), star.size, Color(0.8, 0.9, 1.0, 0.25 + 0.6 * twinkle))

	for tower in _towers:
		var rect := Rect2(tower.x, 470.0 - tower.h, tower.w, tower.h)
		draw_rect(rect, Color(0.045, 0.02, 0.08))
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 2), Color(0.5, 0.2, 0.55, 0.5))
		var wx := rect.position.x + 8.0
		while wx < rect.position.x + rect.size.x - 6.0:
			if int(wx * 0.3) % 4 == 0:
				draw_rect(Rect2(wx, rect.position.y + 12.0 + fmod(wx, 28.0), 2, 3), Color(1.0, 0.5, 0.8, 0.45))
			wx += 13.0

	draw_rect(Rect2(0, 465, 960, 2), Color(1.0, 0.35, 0.72, 0.35))
	draw_rect(Rect2(0, 467, 960, 73), Color(0.02, 0.01, 0.04))
