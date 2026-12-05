extends Node
## Auto-play traversal check for all three stages. Enemies and hazards are
## removed so this only verifies that the level geometry can be traversed and
## that stage 3 reaches (and defeats) the boss.

func _ready() -> void:
	var failed := false
	for stage_no in [1, 2, 3]:
		var ok := await _run_stage(stage_no)
		if not ok:
			failed = true
	if failed:
		printerr("PLAYTHROUGH FAILED")
		get_tree().quit(1)
	else:
		print("PLAYTHROUGH OK: all stages")
		get_tree().quit(0)


func _run_stage(stage_no: int) -> bool:
	print("PLAYTHROUGH: stage %d" % stage_no)
	GameState.current_stage = stage_no
	GameState.score = 0
	var scene: PackedScene = load("res://scenes/stage.tscn")
	var stage := scene.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Remove combat obstacles; keep terrain, boss and the player.
	for child in stage.get_children():
		if child is Walker or child is Drone or child is Turret or child is Hazard or child is Pickup:
			child.queue_free()
	await get_tree().process_frame

	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		printerr("PLAYTHROUGH FAIL: stage %d has no player" % stage_no)
		stage.queue_free()
		return false
	player.hp = 99

	var boss: Boss = get_tree().get_first_node_in_group("boss")
	var frame := 0
	var jump_period := 34
	while frame < 4200:
		var state := String(stage.get("state"))
		if state != "play":
			break
		if stage_no == 3 and boss != null and boss.activated:
			break
		Input.action_press("move_right")
		var phase := frame % jump_period
		if phase == 0:
			Input.action_press("jump")
		elif phase == 9:
			Input.action_release("jump")
		await get_tree().physics_frame
		frame += 1
	Input.action_release("move_right")
	Input.action_release("jump")
	await get_tree().physics_frame

	var state := String(stage.get("state"))
	var x := player.global_position.x
	var result := false
	if stage_no == 3:
		if boss == null or not boss.activated:
			printerr("PLAYTHROUGH FAIL: stage 3 boss was not reached (x=%.1f)" % x)
		else:
			boss.take_damage(Boss.MAX_HP)
			await get_tree().create_timer(2.4, true).timeout
			if String(stage.get("state")) == "clear":
				print("PLAYTHROUGH: stage 3 boss defeated (x=%.1f)" % x)
				result = true
			else:
				printerr("PLAYTHROUGH FAIL: stage 3 did not clear after boss")
	else:
		if state == "clear":
			print("PLAYTHROUGH: stage %d goal reached in %d frames (x=%.1f)" % [stage_no, frame, x])
			result = true
		else:
			printerr("PLAYTHROUGH FAIL: stage %d goal not reached (x=%.1f, state=%s)" % [stage_no, x, state])

	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	return result
