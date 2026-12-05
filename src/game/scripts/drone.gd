class_name Drone
extends CharacterBody2D
## Floating sine-wave enemy.

var hp := 2
var _base := Vector2.ZERO
var _phase := 0.0
var _time := 0.0
var _flash := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_base = position
	_phase = randf() * TAU
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 18)
	shape.shape = rect
	add_child(shape)

	var contact := Area2D.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.monitoring = true
	var contact_shape := CollisionShape2D.new()
	var contact_rect := RectangleShape2D.new()
	contact_rect.size = Vector2(28, 22)
	contact_shape.shape = contact_rect
	contact.add_child(contact_shape)
	contact.body_entered.connect(_on_contact)
	add_child(contact)
	z_index = 4


func _physics_process(delta: float) -> void:
	_time += delta
	position = _base + Vector2(sin(_time * 1.1 + _phase) * 70.0, sin(_time * 2.2 + _phase) * 18.0)
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
		modulate = Color(2.0, 1.5, 1.5) if _flash > 0.0 else Color.WHITE
	queue_redraw()


func take_damage(amount: int) -> void:
	hp -= amount
	_flash = 0.1
	AudioManager.play_sfx("boss_hit")
	if hp <= 0:
		GameState.add_score(200)
		AudioManager.play_sfx("enemy_die")
		FX.ring(get_parent(), global_position, Color(0.55, 0.9, 1.0), 10, 200.0)
		queue_free()
	else:
		FX.burst(get_parent(), global_position, Color(0.6, 0.95, 1.0), 5, 110.0, 3.0)


func _on_contact(body: Node2D) -> void:
	if body.has_method("hurt"):
		body.hurt(1, global_position)


func _draw() -> void:
	var bob := sin(_time * 9.0) * 2.0
	draw_line(Vector2(-14, -10 + bob), Vector2(14, -10 - bob), Color(0.4, 0.8, 1.0), 2.0)
	draw_line(Vector2(-14, -10 + bob), Vector2(-14, -14 + bob), Color(0.7, 0.95, 1.0), 2.0)
	draw_line(Vector2(14, -10 - bob), Vector2(14, -14 - bob), Color(0.7, 0.95, 1.0), 2.0)
	var points := PackedVector2Array([
		Vector2(0, -10), Vector2(12, 0), Vector2(0, 10), Vector2(-12, 0)
	])
	draw_colored_polygon(points, Color(0.1, 0.25, 0.35))
	draw_polyline(PackedVector2Array([Vector2(0, -9), Vector2(11, 0), Vector2(0, 9), Vector2(-11, 0), Vector2(0, -9)]), Color(0.4, 0.95, 1.0), 2.0)
	draw_circle(Vector2(0, 0), 4.0, Color(1.0, 0.3, 0.35))
	draw_circle(Vector2(0, 0), 1.8, Color(1.0, 0.9, 0.85))
