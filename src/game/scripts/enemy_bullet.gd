class_name EnemyBullet
extends Area2D
## Projectile fired by turrets and the boss.

const LIFETIME := 5.0

var velocity := Vector2.ZERO
var _life := LIFETIME
var _phase := 0.0


func setup(start: Vector2, vel: Vector2) -> void:
	global_position = start
	velocity = vel


func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_phase = randf() * TAU
	z_index = 19


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_life -= delta
	_phase += delta * 10.0
	if _life <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + sin(_phase) * 0.18
	draw_circle(Vector2.ZERO, 7.0 * pulse, Color(1.0, 0.2, 0.25, 0.25))
	draw_circle(Vector2.ZERO, 4.5 * pulse, Color(1.0, 0.25, 0.35))
	draw_circle(Vector2.ZERO, 2.0, Color(1.0, 0.9, 0.8))


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("hurt"):
		body.hurt(1, global_position)
	queue_free()
