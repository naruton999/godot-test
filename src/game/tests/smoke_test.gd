extends Node
## Headless smoke test: validates audio files, all three stages, spawning,
## player movement and shooting, and the boss.

var _failures: Array[String] = []


func _ready() -> void:
	print("SMOKE: start")
	_check_audio()
	for stage_no in [1, 2, 3]:
		await _check_stage(stage_no)
	if _failures.is_empty():
		print("SMOKE OK: all checks passed")
		get_tree().quit(0)
	else:
		for message in _failures:
			printerr("SMOKE FAIL: %s" % message)
		print("SMOKE FAILED: %d problem(s)" % _failures.size())
		get_tree().quit(1)


func _fail(message: String) -> void:
	_failures.append(message)


func _check_audio() -> void:
	var bgm := ["title", "stage1", "stage2", "stage3", "boss"]
	for key in bgm:
		var path := "res://assets/audio/bgm_%s.wav" % key
		var stream = load(path)
		if stream == null:
			_fail("missing %s" % path)
		elif stream is AudioStreamWAV:
			if stream.get_length() < 4.0:
				_fail("%s is shorter than 4 seconds" % path)
	var sfx := ["jump", "shoot", "hurt", "enemy_shot", "boss_shot", "enemy_die", "pickup", "heal", "boss_hit", "boss_die", "clear", "gameover", "menu", "land"]
	for key in sfx:
		var path := "res://assets/audio/sfx_%s.wav" % key
		if load(path) == null:
			_fail("missing %s" % path)

	AudioManager.play_bgm("title")
	var bgm_node = AudioManager.get_node_or_null("BGM")
	if bgm_node == null or bgm_node.stream == null:
		_fail("BGM player did not receive a stream")
	elif not bgm_node.stream is AudioStreamWAV:
		_fail("BGM stream is not an AudioStreamWAV")
	else:
		if bgm_node.stream.loop_mode != AudioStreamWAV.LOOP_FORWARD:
			_fail("BGM stream is not set to loop")
		if bgm_node.stream.loop_end <= 0:
			_fail("BGM stream has an invalid loop end")
	AudioManager.stop_bgm()


func _check_stage(stage_no: int) -> void:
	print("SMOKE: stage %d" % stage_no)
	GameState.current_stage = stage_no
	GameState.score = stage_no * 1000

	var scene: PackedScene = load("res://scenes/stage.tscn")
	var stage := scene.instantiate()
	add_child(stage)
	await get_tree().process_frame
	await get_tree().physics_frame

	var width: int = stage.get("level_w")
	var height: int = stage.get("level_h")
	if width < 70 or height != 17:
		_fail("stage %d level size is %dx%d" % [stage_no, width, height])

	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		_fail("stage %d has no player" % stage_no)
		stage.queue_free()
		await get_tree().process_frame
		return

	var start_x := player.global_position.x
	Input.action_press("move_right")
	Input.action_press("shoot")
	for i in 30:
		await get_tree().physics_frame
	Input.action_release("move_right")
	Input.action_release("shoot")
	await get_tree().physics_frame

	if player.global_position.x <= start_x + 24.0:
		_fail("stage %d player did not move right (%.1f -> %.1f)" % [stage_no, start_x, player.global_position.x])
	if player.hp <= 0:
		_fail("stage %d player died during the smoke run" % stage_no)
	if get_tree().get_first_node_in_group("player_bullet") == null:
		_fail("stage %d produced no player bullets" % stage_no)
	var x_after := player.global_position.x
	var hp_after := player.hp

	if stage_no == 3:
		var boss = get_tree().get_first_node_in_group("boss")
		if boss == null:
			_fail("stage 3 has no boss")
		else:
			if boss.hp <= 0:
				_fail("stage 3 boss has no HP")
			if not boss.has_method("activate"):
				_fail("stage 3 boss cannot activate")
			boss.activate()
			boss.take_damage(Boss.MAX_HP)
			await get_tree().physics_frame
			if not boss.dead:
				_fail("stage 3 boss did not die after full damage")
			await get_tree().create_timer(2.4, true).timeout
			if String(stage.get("state")) != "clear":
				_fail("stage 3 boss defeat did not reach clear state")
			get_tree().paused = false
	else:
		if get_tree().get_first_node_in_group("boss") != null:
			_fail("stage %d unexpectedly has a boss" % stage_no)
		var goal = get_tree().get_first_node_in_group("goal")
		if goal == null:
			_fail("stage %d has no goal" % stage_no)
		else:
			player.global_position = goal.global_position
			for i in 6:
				await get_tree().physics_frame
			if String(stage.get("state")) != "clear":
				_fail("stage %d goal did not reach clear state" % stage_no)
			get_tree().paused = false

	stage.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	print("SMOKE: stage %d done (x=%.1f hp=%d)" % [stage_no, x_after, hp_after])
