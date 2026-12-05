class_name Goal
extends Area2D
## Stage exit portal.

signal reached

var _time := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 64)
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_body_entered)
	z_index = 2
	add_to_group("goal")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.85 + 0.15 * sin(_time * 3.0)
	for i in 3:
		var radius := (16.0 + i * 8.0) * pulse
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.5, 0.9, 0.8 - i * 0.2), 3.0)
	draw_circle(Vector2.ZERO, 10.0, Color(0.8, 0.4, 1.0, 0.35))
	draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.95, 1.0))


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		reached.emit()
