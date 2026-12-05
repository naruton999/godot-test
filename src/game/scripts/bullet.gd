class_name Bullet
extends Area2D
## Player projectile.

const SPEED := 760.0
const LIFETIME := 2.0

var direction := 1
var _life := LIFETIME


func setup(dir: int) -> void:
	direction = dir


func _ready() -> void:
	collision_layer = 8
	collision_mask = 5
	monitoring = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 6)
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_body_entered)
	z_index = 20
	add_to_group("player_bullet")


func _physics_process(delta: float) -> void:
	position.x += direction * SPEED * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-9, -3, 18, 6), Color(0.55, 0.25, 0.05, 0.9))
	draw_rect(Rect2(-7, -2, 14, 4), Color(1.0, 0.85, 0.35))
	draw_rect(Rect2(-4, -1, 8, 2), Color(1.0, 1.0, 0.9))


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(1)
		FX.burst(get_parent(), global_position, Color(1.0, 0.8, 0.3), 6, 130.0, 3.0)
	queue_free()
