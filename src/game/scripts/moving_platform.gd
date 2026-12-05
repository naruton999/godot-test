class_name MovingPlatform
extends AnimatableBody2D
## Optional moving platform used in stages 2 and 3.

var _base := Vector2.ZERO
var _axis := Vector2.RIGHT
var _distance := 64.0
var _speed := 1.0
var _width := 64.0
var _time := 0.0


func setup(start: Vector2, axis: Vector2, distance: float, speed: float, width: float) -> void:
	position = start
	_base = start
	_axis = axis
	_distance = distance
	_speed = speed
	_width = width


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(_width, 12)
	shape.shape = rect
	add_child(shape)
	z_index = 1


func _physics_process(delta: float) -> void:
	_time += delta
	position = _base + _axis * sin(_time * _speed) * _distance


func _draw() -> void:
	draw_rect(Rect2(-_width * 0.5, -6, _width, 12), Color(0.12, 0.2, 0.3))
	draw_rect(Rect2(-_width * 0.5, -6, _width, 3), Color(0.5, 0.95, 1.0))
	draw_rect(Rect2(-_width * 0.5 + 2, 3, _width - 4, 2), Color(1.0, 0.35, 0.7, 0.8))
