class_name Boss
extends CharacterBody2D
## Warden Core — the final boss of stage 3.

signal defeated

const MAX_HP := 60
const SHOT_SPEED := 235.0
const DASH_SPEED := 540.0

var hp := MAX_HP
var activated := false
var dead := false

var _home := Vector2.ZERO
var _min_x := 0.0
var _max_x := 0.0
var _time := 0.0
var _cooldown := 1.2
var _state := 0          # 0 idle, 1 volley, 2 ring, 3 telegraph, 4 dash
var _state_t := 0.0
var _shots := 0
var _shot_timer := 0.0
var _dash_dir := 1
var _flash := 0.0
var _player: Node2D


func setup(home: Vector2, min_x: float, max_x: float) -> void:
	position = home
	_home = home
	_min_x = min_x
	_max_x = max_x


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("boss")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(84, 64)
	shape.shape = rect
	add_child(shape)

	var contact := Area2D.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.monitoring = true
	var contact_shape := CollisionShape2D.new()
	var contact_rect := RectangleShape2D.new()
	contact_rect.size = Vector2(96, 76)
	contact_shape.shape = contact_rect
	contact.add_child(contact_shape)
	contact.body_entered.connect(_on_contact)
	add_child(contact)
	z_index = 6


func activate() -> void:
	if dead:
		return
	activated = true
	_cooldown = 0.8


func _physics_process(delta: float) -> void:
	_time += delta
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
		modulate = Color(2.0, 1.6, 1.6) if _flash > 0.0 else Color.WHITE
	if dead:
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	if not activated:
		position = _home + Vector2(sin(_time * 0.7) * 50.0, sin(_time * 1.4) * 14.0)
		queue_redraw()
		return

	match _state:
		0:
			_idle(delta)
		1:
			_volley(delta)
		2:
			_state = 0
			_cooldown = _cooldown_for(1.5)
		3:
			_state_t -= delta
			modulate = Color(2.2, 2.2, 2.2) if int(_time * 22.0) % 2 == 0 else Color(1.5, 0.6, 0.6)
			if _state_t <= 0.0:
				_state = 4
				_state_t = 0.62
				_dash_dir = 1 if (_player == null or _player.global_position.x > global_position.x) else -1
				AudioManager.play_sfx("boss_shot")
		4:
			_dash(delta)
	if _state != 3 and _flash <= 0.0:
		modulate = Color.WHITE
	position.x = clampf(position.x, _min_x, _max_x)
	queue_redraw()


func _idle(delta: float) -> void:
	var target := _home + Vector2(sin(_time * 0.7) * 70.0, sin(_time * 1.6) * 18.0)
	position = position.lerp(target, minf(1.0, delta * 2.2))
	_cooldown -= delta
	if _cooldown <= 0.0:
		_start_attack()


func _start_attack() -> void:
	var choice := randi() % 3
	if choice == 0:
		_state = 1
		_shots = 3
		_shot_timer = 0.0
	elif choice == 1:
		_state = 2
		_fire_ring()
		_cooldown = _cooldown_for(1.5)
	else:
		_state = 3
		_state_t = 0.55
		modulate = Color(2.2, 2.2, 2.2)


func _volley(delta: float) -> void:
	var target := _home + Vector2(sin(_time * 0.7) * 70.0, sin(_time * 1.6) * 18.0)
	position = position.lerp(target, minf(1.0, delta * 2.0))
	_shot_timer -= delta
	if _shots > 0 and _shot_timer <= 0.0:
		_shots -= 1
		_shot_timer = 0.15
		var spread := (_shots - 1) * 0.16
		_fire_aimed(spread)
		if _shots <= 0:
			_state = 0
			_cooldown = _cooldown_for(1.25)


func _dash(delta: float) -> void:
	position.x += _dash_dir * DASH_SPEED * delta
	_state_t -= delta
	if _state_t <= 0.0 or position.x <= _min_x or position.x >= _max_x:
		_state = 0
		_cooldown = _cooldown_for(1.7)
		FX.burst(get_parent(), global_position, Color(1.0, 0.5, 0.2), 10, 180.0, 4.0)


func _cooldown_for(base: float) -> float:
	var ratio := float(hp) / float(MAX_HP)
	if ratio > 0.66:
		return base
	if ratio > 0.33:
		return base * 0.8
	return base * 0.62


func _aim_direction() -> Vector2:
	if _player == null:
		return Vector2.LEFT
	return (_player.global_position - global_position).normalized()


func _fire_aimed(spread: float) -> void:
	var dir := _aim_direction().rotated(spread)
	_spawn_bullet(dir)


func _fire_ring() -> void:
	for i in 12:
		_spawn_bullet(Vector2.RIGHT.rotated(TAU * float(i) / 12.0))
	AudioManager.play_sfx("boss_shot")


func _spawn_bullet(direction: Vector2) -> void:
	var bullet := EnemyBullet.new()
	bullet.setup(global_position + direction * 46.0, direction * SHOT_SPEED)
	get_parent().add_child(bullet)


func take_damage(amount: int) -> void:
	if dead or not activated:
		return
	hp -= amount
	_flash = 0.08
	AudioManager.play_sfx("boss_hit")
	FX.burst(get_parent(), global_position, Color(1.0, 0.7, 0.3), 4, 90.0, 3.0)
	if hp <= 0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	activated = false
	collision_layer = 0
	AudioManager.play_sfx("boss_die")
	for i in 6:
		var offset := Vector2(randf_range(-50, 50), randf_range(-40, 40))
		FX.ring(get_parent(), global_position + offset, Color(1.0, randf_range(0.3, 0.8), 0.3), 10, randf_range(160, 320))
	visible = false
	defeated.emit()


func _on_contact(body: Node2D) -> void:
	if not activated or dead:
		return
	if body.has_method("hurt"):
		body.hurt(1, global_position)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 54.0, Color(1.0, 0.2, 0.1, 0.07))
	draw_set_transform(Vector2.ZERO, _time * 0.7, Vector2.ONE)
	draw_arc(Vector2.ZERO, 48.0, 0.0, PI * 1.4, 28, Color(1.0, 0.45, 0.15, 0.9), 3.0)
	draw_set_transform(Vector2.ZERO, -_time * 1.1, Vector2.ONE)
	draw_arc(Vector2.ZERO, 57.0, PI * 0.2, PI * 1.5, 28, Color(1.0, 0.2, 0.15, 0.7), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_circle(Vector2.ZERO, 38.0, Color(0.08, 0.02, 0.05))
	draw_circle(Vector2.ZERO, 33.0, Color(0.65, 0.12, 0.08))
	draw_circle(Vector2.ZERO, 24.0, Color(0.95, 0.3, 0.1))
	draw_circle(Vector2.ZERO, 14.0, Color(1.0, 0.75, 0.25))
	draw_circle(Vector2.ZERO, 7.0, Color(1.0, 1.0, 0.85))

	draw_rect(Rect2(-24, -30, 48, 9), Color(0.1, 0.02, 0.05))
	draw_rect(Rect2(-20, -28, 40, 5), Color(1.0, 0.85, 0.5))
	draw_line(Vector2(-38, 18), Vector2(-52, 30), Color(0.9, 0.25, 0.15), 4.0)
	draw_line(Vector2(38, 18), Vector2(52, 30), Color(0.9, 0.25, 0.15), 4.0)
