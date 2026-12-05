class_name Hazard
extends Area2D
## Floor spikes.


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 18)
	shape.shape = rect
	shape.position = Vector2(0, 8)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	z_index = 2


func _draw() -> void:
	var left := PackedVector2Array([Vector2(-15, 14), Vector2(-15, -2), Vector2(-5, 14)])
	var mid := PackedVector2Array([Vector2(-5, 14), Vector2(0, -4), Vector2(5, 14)])
	var right := PackedVector2Array([Vector2(5, 14), Vector2(15, -2), Vector2(15, 14)])
	draw_colored_polygon(left, Color(0.95, 0.25, 0.45))
	draw_colored_polygon(mid, Color(0.95, 0.25, 0.45))
	draw_colored_polygon(right, Color(0.95, 0.25, 0.45))
	draw_line(Vector2(-15, -2), Vector2(-5, 14), Color(1.0, 0.7, 0.8), 1.5)
	draw_line(Vector2(0, -4), Vector2(5, 14), Color(1.0, 0.7, 0.8), 1.5)
	draw_rect(Rect2(-15, 12, 30, 4), Color(0.4, 0.05, 0.15))


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("hurt"):
		body.hurt(1, global_position)
