class_name Pickup
extends Area2D
## Stardust (score) or repair cell (heal).

var kind := "star"
var _base_y := 0.0
var _time := 0.0


func setup(value: String) -> void:
	kind = value


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_base_y = position.y
	_time = randf() * TAU
	z_index = 3


func _process(delta: float) -> void:
	_time += delta * 3.0
	position.y = _base_y + sin(_time) * 4.0
	queue_redraw()


func _draw() -> void:
	if kind == "heal":
		var glow := 0.65 + 0.35 * sin(_time * 1.6)
		draw_circle(Vector2.ZERO, 13.0, Color(0.25, 1.0, 0.55, 0.16 * glow))
		draw_rect(Rect2(-9, -3, 18, 6), Color(0.3, 1.0, 0.6))
		draw_rect(Rect2(-3, -9, 6, 18), Color(0.3, 1.0, 0.6))
		draw_rect(Rect2(-6, -2, 12, 4), Color(0.85, 1.0, 0.9))
		draw_rect(Rect2(-2, -6, 4, 12), Color(0.85, 1.0, 0.9))
	else:
		var spin := _time * 0.9
		var points := PackedVector2Array()
		for i in 4:
			var angle := spin + TAU * float(i) / 4.0
			var radius := 11.0 if i % 2 == 0 else 6.0
			points.append(Vector2.RIGHT.rotated(angle) * radius)
		draw_circle(Vector2.ZERO, 12.0, Color(0.35, 0.9, 1.0, 0.14))
		draw_colored_polygon(points, Color(0.5, 0.95, 1.0))
		draw_circle(Vector2.ZERO, 3.4, Color(1.0, 1.0, 1.0))


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	if kind == "heal":
		body.heal(1)
		AudioManager.play_sfx("heal")
		FX.burst(get_parent(), global_position, Color(0.4, 1.0, 0.6), 8, 120.0, 3.0)
	else:
		GameState.add_score(100)
		AudioManager.play_sfx("pickup")
		FX.burst(get_parent(), global_position, Color(0.6, 0.95, 1.0), 6, 110.0, 3.0)
	queue_free()
