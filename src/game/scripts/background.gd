class_name StageBackground
extends Control
## Parallax starfield and skyline, drawn without textures.

var stage := 1
var camera: Camera2D
var level_width := 3000.0

var _time := 0.0
var _stars: Array = []
var _towers: Array = []

var _sky_top := Color(0.06, 0.02, 0.12)
var _sky_bottom := Color(0.24, 0.05, 0.26)
var _accent := Color(1.0, 0.36, 0.78)
var _far := Color(0.10, 0.04, 0.17)
var _near := Color(0.05, 0.02, 0.09)


func setup(stage_no: int, cam: Camera2D, width: float) -> void:
	stage = stage_no
	camera = cam
	level_width = width
	_apply_palette()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + stage_no * 131
	for i in 110:
		_stars.append({
			"x": rng.randf_range(0.0, 1400.0),
			"y": rng.randf_range(0.0, 420.0),
			"depth": rng.randf_range(0.08, 0.55),
			"size": rng.randf_range(0.5, 2.0),
			"phase": rng.randf_range(0.0, TAU),
		})
	for layer in 2:
		var list: Array = []
		for i in 26:
			list.append({
				"x": rng.randf_range(0.0, 1600.0),
				"w": rng.randf_range(36.0, 110.0),
				"h": rng.randf_range(70.0, 230.0) if layer == 0 else rng.randf_range(36.0, 130.0),
				"spark": rng.randf_range(0.0, 1.0),
			})
		_towers.append(list)


func _apply_palette() -> void:
	match stage:
		2:
			_sky_top = Color(0.01, 0.04, 0.10)
			_sky_bottom = Color(0.03, 0.22, 0.28)
			_accent = Color(0.36, 1.0, 1.0)
			_far = Color(0.03, 0.10, 0.18)
			_near = Color(0.01, 0.05, 0.09)
		3:
			_sky_top = Color(0.07, 0.01, 0.04)
			_sky_bottom = Color(0.30, 0.07, 0.03)
			_accent = Color(1.0, 0.55, 0.24)
			_far = Color(0.13, 0.03, 0.05)
			_near = Color(0.07, 0.01, 0.03)
		_:
			_sky_top = Color(0.06, 0.02, 0.12)
			_sky_bottom = Color(0.24, 0.05, 0.26)
			_accent = Color(1.0, 0.36, 0.78)
			_far = Color(0.10, 0.04, 0.17)
			_near = Color(0.05, 0.02, 0.09)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(960, 540)
	position = Vector2.ZERO
	z_index = -100


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bands := 14
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := _sky_top.lerp(_sky_bottom, t)
		draw_rect(Rect2(0, i * 540.0 / bands, 960, 540.0 / bands + 1.0), color)

	var cam_x := 0.0
	if camera != null and is_instance_valid(camera):
		cam_x = camera.get_screen_center_position().x

	draw_circle(Vector2(480, 390), 260.0, Color(_accent.r, _accent.g, _accent.b, 0.06))
	draw_circle(Vector2(480, 390), 150.0, Color(_accent.r, _accent.g, _accent.b, 0.05))

	for star in _stars:
		var sx := fposmod(star.x - cam_x * star.depth, 1200.0) - 120.0
		if sx < -10.0 or sx > 970.0:
			continue
		var twinkle := 0.55 + 0.45 * sin(_time * 1.7 + star.phase)
		var color := Color(0.75, 0.9, 1.0, 0.25 + 0.55 * twinkle)
		draw_circle(Vector2(sx, star.y), star.size, color)

	for layer in 2:
		var factor := 0.22 if layer == 0 else 0.4
		var base_color := _far if layer == 0 else _near
		var bottom := 470.0 if layer == 0 else 540.0
		for tower in _towers[layer]:
			var sx := fposmod(tower.x - cam_x * factor + 300.0, 1700.0) - 300.0
			if sx < -160.0 or sx > 1120.0:
				continue
			var rect := Rect2(sx, bottom - tower.h, tower.w, tower.h)
			draw_rect(rect, base_color)
			draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 3), Color(base_color.r + 0.1, base_color.g + 0.1, base_color.b + 0.1, 0.9))
			if tower.spark > 0.55:
				var wx := rect.position.x + 8.0
				while wx < rect.position.x + rect.size.x - 6.0:
					if int(wx * 0.37) % 5 == 0:
						draw_rect(Rect2(wx, rect.position.y + 14.0 + fmod(wx, 40.0), 2, 2), Color(_accent.r, _accent.g, _accent.b, 0.55))
					wx += 12.0

	draw_rect(Rect2(0, 468, 960, 2), Color(_accent.r, _accent.g, _accent.b, 0.35))
