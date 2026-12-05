class_name HUD
extends CanvasLayer
## In-game overlay: stage name, score, hearts and boss health.

const BAR_WIDTH := 300.0

var player: Player
var boss: Boss
var stage_no := 1
var stage_name := ""

var _score_label: Label
var _hearts: Array[Polygon2D] = []
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_label: Label
var _banner: Label
var _banner_tween: Tween
var _accent := Color(1.0, 0.4, 0.8)


func setup(p: Player, b: Boss, no: int, nm: String) -> void:
	player = p
	boss = b
	stage_no = no
	stage_name = nm
	layer = 10
	_build()


func _build() -> void:
	var stage_label := _make_label("STAGE %d   %s" % [stage_no, stage_name], 18, Vector2(24, 16), Vector2(560, 30), HORIZONTAL_ALIGNMENT_LEFT, Color(0.85, 0.95, 1.0))
	stage_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	stage_label.add_theme_constant_override("outline_size", 5)

	_score_label = _make_label("SCORE  000000", 20, Vector2(576, 16), Vector2(360, 30), HORIZONTAL_ALIGNMENT_RIGHT, Color(1.0, 0.86, 0.5))

	var hp_label := _make_label("HP", 16, Vector2(24, 52), Vector2(40, 24), HORIZONTAL_ALIGNMENT_LEFT, Color(0.7, 0.85, 1.0))
	hp_label.add_theme_constant_override("outline_size", 4)

	for i in 3:
		var pos := Vector2(82 + i * 28, 66)
		var back := Polygon2D.new()
		back.polygon = PackedVector2Array([Vector2(0, -11), Vector2(11, 0), Vector2(0, 11), Vector2(-11, 0)])
		back.color = Color(0.03, 0.02, 0.06, 0.9)
		back.position = pos
		add_child(back)
		var heart := Polygon2D.new()
		heart.polygon = PackedVector2Array([Vector2(0, -9), Vector2(9, 0), Vector2(0, 9), Vector2(-9, 0)])
		heart.color = Color(1.0, 0.35, 0.7)
		heart.position = pos
		add_child(heart)
		_hearts.append(heart)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.position = Vector2(330, 30)
	_boss_bar_bg.size = Vector2(BAR_WIDTH, 14)
	_boss_bar_bg.color = Color(0.05, 0.02, 0.04, 0.85)
	_boss_bar_bg.visible = false
	add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.position = Vector2(332, 32)
	_boss_bar_fill.size = Vector2(BAR_WIDTH - 4, 10)
	_boss_bar_fill.color = Color(1.0, 0.3, 0.2)
	_boss_bar_fill.visible = false
	add_child(_boss_bar_fill)

	_boss_label = _make_label("WARDEN CORE", 14, Vector2(330, 8), Vector2(BAR_WIDTH, 22), HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.6, 0.35))
	_boss_label.visible = false

	_banner = _make_label("", 30, Vector2(0, 132), Vector2(960, 52), HORIZONTAL_ALIGNMENT_CENTER, _accent)
	_banner.visible = false


func _make_label(text: String, font_size: int, pos: Vector2, box: Vector2, align: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.95))
	label.add_theme_constant_override("outline_size", max(3, int(font_size / 5.0)))
	add_child(label)
	return label


func show_banner(text: String, duration: float = 1.8) -> void:
	if _banner == null:
		return
	_banner.text = text
	_banner.visible = true
	_banner.modulate.a = 1.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(duration)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.45)
	_banner_tween.tween_callback(func() -> void: _banner.visible = false)


func _process(_delta: float) -> void:
	if player != null and is_instance_valid(player):
		_score_label.text = "SCORE  %06d" % GameState.score
		for i in _hearts.size():
			_hearts[i].visible = i < player.hp
	else:
		_score_label.text = "SCORE  %06d" % GameState.score

	if boss != null and is_instance_valid(boss):
		var show_bar: bool = boss.activated and not boss.dead
		_boss_bar_bg.visible = show_bar
		_boss_bar_fill.visible = show_bar
		_boss_label.visible = show_bar
		if show_bar:
			var ratio := clampf(float(boss.hp) / float(Boss.MAX_HP), 0.0, 1.0)
			_boss_bar_fill.size.x = (BAR_WIDTH - 4.0) * ratio
