class_name Turret
extends CharacterBody2D
## Stationary aimed-shot enemy.

const FIRE_INTERVAL := 2.1
const RANGE := 720.0

var hp := 4
var _cooldown := 1.2
var _flash := 0.0
var _aim := 0.0
var _player: Node2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 28)
	shape.shape = rect
	add_child(shape)

	var contact := Area2D.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.monitoring = true
	var contact_shape := CollisionShape2D.new()
	var contact_rect := RectangleShape2D.new()
	contact_rect.size = Vector2(30, 32)
	contact_shape.shape = contact_rect
	contact.add_child(contact_shape)
	contact.body_entered.connect(_on_contact)
	add_child(contact)
	z_index = 4


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
		modulate = Color(2.0, 1.5, 1.5) if _flash > 0.0 else Color.WHITE
	if _player == null:
		return
	var delta_vec := _player.global_position - global_position
	_aim = delta_vec.angle()
	if delta_vec.length() > RANGE:
		queue_redraw()
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_cooldown = FIRE_INTERVAL
		_fire(delta_vec.normalized())
	queue_redraw()


func _fire(direction: Vector2) -> void:
	var bullet := EnemyBullet.new()
	bullet.setup(global_position + direction * 22.0, direction * 255.0)
	get_parent().add_child(bullet)
	AudioManager.play_sfx("enemy_shot")
	FX.burst(get_parent(), global_position + direction * 22.0, Color(1.0, 0.35, 0.3), 3, 70.0, 2.0)


func take_damage(amount: int) -> void:
	hp -= amount
	_flash = 0.1
	AudioManager.play_sfx("boss_hit")
	if hp <= 0:
		GameState.add_score(250)
		AudioManager.play_sfx("enemy_die")
		FX.ring(get_parent(), global_position, Color(1.0, 0.5, 0.25), 12, 210.0)
		queue_free()
	else:
		FX.burst(get_parent(), global_position, Color(1.0, 0.7, 0.3), 5, 110.0, 3.0)


func _on_contact(body: Node2D) -> void:
	if body.has_method("hurt"):
		body.hurt(1, global_position)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 16.0, Color(0.08, 0.05, 0.12))
	draw_circle(Vector2.ZERO, 13.0, Color(0.5, 0.2, 0.3))
	draw_rect(Rect2(-14, 8, 28, 6), Color(0.15, 0.08, 0.15))
	draw_set_transform(Vector2.ZERO, _aim, Vector2.ONE)
	draw_rect(Rect2(6, -4, 18, 8), Color(0.85, 0.35, 0.3))
	draw_rect(Rect2(20, -3, 6, 6), Color(1.0, 0.8, 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.35, 0.3))
	draw_circle(Vector2.ZERO, 2.5, Color(1.0, 0.9, 0.8))
