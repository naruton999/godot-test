extends Control
## Ending screen.

var _time := 0.0
var _stars: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_backdrop()
	_build_ui()
	AudioManager.play_bgm("title")
	queue_redraw()


func _build_backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 130:
		_stars.append({
			"x": rng.randf_range(0.0, 960.0),
			"y": rng.randf_range(0.0, 420.0),
			"size": rng.randf_range(0.5, 2.0),
			"phase": rng.randf_range(0.0, TAU),
		})


func _build_ui() -> void:
	_label("MISSION COMPLETE", 54, Vector2(0, 78), Vector2(960, 70), Color(1.0, 0.5, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	_label("THE WARDEN CORE IS SILENT.\nHALO'S STARDUST DRIFTS FREE AGAIN.", 20, Vector2(0, 172), Vector2(960, 70), Color(0.62, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	var total := int(GameState.run_seconds)
	var minutes := total / 60
	var seconds := total % 60
	_label("FINAL SCORE   %06d" % GameState.score, 28, Vector2(0, 300), Vector2(960, 40), Color(1.0, 0.88, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	_label("TIME   %02d:%02d" % [minutes, seconds], 20, Vector2(0, 342), Vector2(960, 30), Color(0.85, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_label("BEST   %06d" % GameState.best_score, 20, Vector2(0, 374), Vector2(960, 30), Color(0.85, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_label("PRESS ENTER TO RETURN", 22, Vector2(0, 470), Vector2(960, 34), Color(1.0, 0.9, 0.6), HORIZONTAL_ALIGNMENT_CENTER)


func _label(text: String, font_size: int, pos: Vector2, box: Vector2, color: Color, align: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.0, 0.03, 0.95))
	label.add_theme_constant_override("outline_size", max(3, int(font_size / 6.0)))
	add_child(label)
	return label


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("menu")
		GameState.go_title()


func _draw() -> void:
	for i in 18:
		var t := float(i) / 17.0
		var color := Color(0.01, 0.02, 0.06).lerp(Color(0.08, 0.18, 0.30), t)
		draw_rect(Rect2(0, i * 540.0 / 18.0, 960, 540.0 / 18.0 + 1.0), color)
	draw_circle(Vector2(480, 250), 230.0, Color(0.4, 0.9, 1.0, 0.05))
	for star in _stars:
		var twinkle := 0.5 + 0.5 * sin(_time * 1.8 + star.phase)
		draw_circle(Vector2(star.x, star.y), star.size, Color(0.85, 0.95, 1.0, 0.2 + 0.6 * twinkle))
	# A tiny Lumi drifting in the distance.
	var bob := sin(_time * 2.0) * 3.0
	draw_rect(Rect2(474, 428 + bob, 12, 16), Color(0.9, 0.96, 1.0))
	draw_rect(Rect2(476, 432 + bob, 8, 4), Color(0.45, 0.95, 1.0))
	draw_circle(Vector2(480, 424 + bob), 6.0, Color(1.0, 0.4, 0.75))
