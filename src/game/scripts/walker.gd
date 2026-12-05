class_name Walker
extends CharacterBody2D
## Ground patrol enemy.

const SPEED := 62.0
const GRAVITY := 1800.0

var hp := 2
var direction := -1
var _flash := 0.0
var _ray: RayCast2D
var _time := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 26)
	shape.shape = rect
	add_child(shape)

	var contact := Area2D.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.monitoring = true
	var contact_shape := CollisionShape2D.new()
	var contact_rect := RectangleShape2D.new()
	contact_rect.size = Vector2(28, 30)
	contact_shape.shape = contact_rect
	contact.add_child(contact_shape)
	contact.body_entered.connect(_on_contact)
	add_child(contact)

	_ray = RayCast2D.new()
	_ray.position = Vector2(12, 0)
	_ray.target_position = Vector2(0, 26)
	_ray.collision_mask = 1
	_ray.enabled = true
	add_child(_ray)
	z_index = 4
	_time = randf() * TAU


func _physics_process(delta: float) -> void:
	_time += delta
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
		modulate = Color(2.0, 1.5, 1.5) if _flash > 0.0 else Color.WHITE

	velocity.y = min(velocity.y + GRAVITY * delta, 900.0)
	velocity.x = direction * SPEED
	move_and_slide()

	if is_on_wall():
		direction = -direction
	if is_on_floor():
		_ray.position = Vector2(12.0 * direction, 0)
		_ray.force_raycast_update()
		if not _ray.is_colliding():
			direction = -direction
	queue_redraw()


func take_damage(amount: int) -> void:
	hp -= amount
	_flash = 0.1
	AudioManager.play_sfx("boss_hit")
	if hp <= 0:
		GameState.add_score(150)
		AudioManager.play_sfx("enemy_die")
		FX.ring(get_parent(), global_position, Color(1.0, 0.45, 0.3), 10, 190.0)
		queue_free()
	else:
		FX.burst(get_parent(), global_position, Color(1.0, 0.7, 0.4), 5, 110.0, 3.0)


func _on_contact(body: Node2D) -> void:
	if body.has_method("hurt"):
		body.hurt(1, global_position)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(direction), 1.0))
	var walk := sin(_time * 12.0) * 2.0
	draw_rect(Rect2(-12, -13, 24, 24), Color(0.09, 0.02, 0.08))
	draw_rect(Rect2(-10, -11, 20, 20), Color(0.72, 0.18, 0.24))
	draw_rect(Rect2(-9, 6, 6, 9 + walk), Color(0.3, 0.05, 0.1))
	draw_rect(Rect2(3, 6, 6, 9 - walk), Color(0.3, 0.05, 0.1))
	draw_rect(Rect2(-7, -7, 9, 6), Color(1.0, 0.85, 0.4))
	draw_rect(Rect2(4, -7, 5, 6), Color(1.0, 0.4, 0.3))
	draw_line(Vector2(8, -14), Vector2(12, -21), Color(0.9, 0.3, 0.3), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
