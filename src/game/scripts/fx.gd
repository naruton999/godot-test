class_name FX
extends Node2D
## Tiny code-only particle bursts (no textures required).


static func burst(parent: Node, world_position: Vector2, color: Color, count: int = 8, speed: float = 170.0, size: float = 4.0) -> void:
	if parent == null:
		return
	var fx := FX.new()
	fx.position = world_position
	fx.z_index = 60
	parent.add_child(fx)
	for i in count:
		var shard := ColorRect.new()
		shard.color = color
		shard.size = Vector2(size, size)
		shard.position = -shard.size * 0.5
		fx.add_child(shard)
		var direction := Vector2.RIGHT.rotated(randf() * TAU)
		var distance := speed * randf_range(0.35, 1.0)
		var tween := fx.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", shard.position + direction * distance, 0.32)
		tween.tween_property(shard, "modulate:a", 0.0, 0.32)
	fx.get_tree().create_timer(0.4).timeout.connect(fx.queue_free)


static func ring(parent: Node, world_position: Vector2, color: Color, count: int = 12, speed: float = 240.0) -> void:
	if parent == null:
		return
	var fx := FX.new()
	fx.position = world_position
	fx.z_index = 60
	parent.add_child(fx)
	for i in count:
		var shard := ColorRect.new()
		shard.color = color
		shard.size = Vector2(3, 9)
		shard.position = Vector2(-1.5, -4.5)
		fx.add_child(shard)
		var angle := TAU * float(i) / float(count)
		var tween := fx.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", shard.position + Vector2.RIGHT.rotated(angle) * speed, 0.4)
		tween.tween_property(shard, "rotation", angle, 0.4)
		tween.tween_property(shard, "modulate:a", 0.0, 0.4)
	fx.get_tree().create_timer(0.5).timeout.connect(fx.queue_free)
