class_name Player
extends CharacterBody2D
## Lumi, the salvage robot. Movement, shooting, damage and respawn.

signal died

const RUN_SPEED := 230.0
const ACCEL := 2200.0
const FRICTION := 2600.0
const GRAVITY := 1900.0
const MAX_FALL := 900.0
const JUMP_SPEED := -640.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1
const SHOOT_INTERVAL := 0.16
const INVULN_TIME := 1.2
const MAX_HP := 3

var hp := MAX_HP
var facing := 1
var active := true
var is_dead := false
var invuln := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var shoot_timer := 0.0
var checkpoint := Vector2.ZERO
var anim_time := 0.0
var _checkpoint_timer := 0.0
var _was_on_floor := false
var _muzzle_flash := 0.0
var _camera: Camera2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	add_to_group("player")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 30)
	shape.shape = rect
	add_child(shape)
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 9.0
	add_child(_camera)
	_camera.reset_smoothing()
	checkpoint = global_position
	z_index = 5
	queue_redraw()


func set_camera_limits(level_size: Vector2) -> void:
	if _camera == null:
		_camera = get_node_or_null("Camera")
	if _camera == null:
		return
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(level_size.x)
	_camera.limit_bottom = int(level_size.y)


func set_active(value: bool) -> void:
	active = value
	if not active:
		velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	anim_time += delta
	_muzzle_flash = max(0.0, _muzzle_flash - delta)
	if invuln > 0.0:
		invuln = max(0.0, invuln - delta)
		modulate.a = 0.45 if int(invuln * 18.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0

	if is_dead or not active:
		queue_redraw()
		return

	var was_on_floor := is_on_floor()
	if was_on_floor:
		coyote = COYOTE_TIME
	else:
		coyote = max(0.0, coyote - delta)
		velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL)

	_checkpoint_timer -= delta
	if was_on_floor and _checkpoint_timer <= 0.0:
		checkpoint = global_position
		_checkpoint_timer = 0.25

	var input_x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	if absf(input_x) > 0.01:
		facing = 1 if input_x > 0.0 else -1
		velocity.x = move_toward(velocity.x, input_x * RUN_SPEED, ACCEL * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	else:
		jump_buffer = max(0.0, jump_buffer - delta)

	if jump_buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_SPEED
		jump_buffer = 0.0
		coyote = 0.0
		AudioManager.play_sfx("jump")
		FX.burst(get_parent(), global_position + Vector2(0, 14), Color(0.6, 0.9, 1.0, 0.8), 5, 80.0, 3.0)

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45

	shoot_timer = max(0.0, shoot_timer - delta)
	if Input.is_action_pressed("shoot") and shoot_timer <= 0.0:
		_shoot()
		shoot_timer = SHOOT_INTERVAL

	var fall_speed := velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor and fall_speed > 320.0:
		AudioManager.play_sfx("land")
		FX.burst(get_parent(), global_position + Vector2(0, 14), Color(0.7, 0.8, 1.0, 0.7), 5, 90.0, 3.0)
	_was_on_floor = is_on_floor()
	queue_redraw()


func _shoot() -> void:
	var bullet := Bullet.new()
	bullet.setup(facing)
	bullet.global_position = global_position + Vector2(18.0 * facing, -2.0)
	get_parent().add_child(bullet)
	_muzzle_flash = 0.06
	AudioManager.play_sfx("shoot")


func hurt(amount: int, from_position: Vector2 = Vector2.ZERO) -> void:
	if invuln > 0.0 or is_dead or not active:
		return
	hp -= amount
	invuln = INVULN_TIME
	AudioManager.play_sfx("hurt")
	FX.burst(get_parent(), global_position, Color(1.0, 0.3, 0.4), 10, 190.0, 4.0)
	if from_position != Vector2.ZERO:
		velocity.y = -260.0
		velocity.x = 220.0 * signf(global_position.x - from_position.x)
	if hp <= 0:
		_die()


func heal(amount: int) -> void:
	hp = min(MAX_HP, hp + amount)


func respawn_after_fall() -> void:
	if is_dead or not active:
		return
	hp -= 1
	AudioManager.play_sfx("hurt")
	invuln = INVULN_TIME
	if hp <= 0:
		_die()
		return
	global_position = checkpoint
	velocity = Vector2.ZERO
	if _camera != null:
		_camera.reset_smoothing()
	FX.burst(get_parent(), global_position, Color(0.5, 0.8, 1.0), 8, 150.0, 3.0)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	active = false
	hp = 0
	velocity = Vector2.ZERO
	modulate = Color(1.0, 0.5, 0.5, 1.0)
	FX.ring(get_parent(), global_position, Color(1.0, 0.4, 0.6), 14, 260.0)
	died.emit()


func _draw() -> void:
	var body_color := Color(0.88, 0.94, 1.0)
	var outline := Color(0.05, 0.08, 0.18)
	var accent := Color(1.0, 0.32, 0.72)
	var glow := Color(0.45, 0.95, 1.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))

	if not is_on_floor() and not is_dead:
		var flame := 7.0 + sin(anim_time * 40.0) * 2.5
		draw_polygon(
			PackedVector2Array([Vector2(-5, 13), Vector2(5, 13), Vector2(0, 13 + flame)]),
			PackedColorArray([Color(1.0, 0.55, 0.15, 0.9), Color(1.0, 0.55, 0.15, 0.9), Color(1.0, 0.55, 0.15, 0.9)])
		)
		draw_polygon(
			PackedVector2Array([Vector2(-2.5, 13), Vector2(2.5, 13), Vector2(0, 13 + flame * 0.55)]),
			PackedColorArray([Color(1.0, 0.95, 0.5, 0.95), Color(1.0, 0.95, 0.5, 0.95), Color(1.0, 0.95, 0.5, 0.95)])
		)

	var swing := 0.0
	if absf(velocity.x) > 20.0 and is_on_floor():
		swing = sin(anim_time * 15.0) * 3.0
	draw_rect(Rect2(-8, 8 + swing, 6, 8), outline)
	draw_rect(Rect2(2, 8 - swing, 6, 8), outline)

	draw_rect(Rect2(-10, -15, 20, 28), outline)
	draw_rect(Rect2(-8, -13, 16, 24), body_color)
	draw_rect(Rect2(-8, 2, 16, 5), accent)
	draw_rect(Rect2(-7, -9, 12, 7), glow)
	draw_rect(Rect2(-7, -9, 4, 7), Color(1.0, 1.0, 1.0, 0.8))

	draw_line(Vector2(6, -15), Vector2(9, -23), outline, 2.0)
	draw_circle(Vector2(9, -24), 2.6, accent)
	draw_circle(Vector2(9, -24), 1.2, Color(1.0, 0.9, 0.95))

	draw_rect(Rect2(-12, -4, 3, 8), accent)

	if _muzzle_flash > 0.0:
		draw_circle(Vector2(21, -2), 5.0, Color(1.0, 0.95, 0.6, 0.9))
		draw_circle(Vector2(24, -2), 2.5, Color(1.0, 1.0, 1.0, 0.9))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
