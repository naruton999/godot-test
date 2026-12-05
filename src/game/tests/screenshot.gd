extends Node
## Renders reference screenshots under Xvfb (development aid, not part of the game).

const OUT := "user://screenshots"


func _ready() -> void:
	var out_dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await _shot_title()
	await _shot_stage(1, Vector2(28 * 32, 8 * 32), "stage1")
	await _shot_stage(2, Vector2(23 * 32, 8 * 32), "stage2")
	await _shot_stage(3, Vector2(63 * 32, 8 * 32), "stage3")
	await _shot_ending()
	print("SCREENSHOTS: done")
	get_tree().quit(0)


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT) + "/" + name + ".png")
	print("SCREENSHOTS: %s" % name)


func _shot_title() -> void:
	var wrapper := Control.new()
	wrapper.size = Vector2(960, 540)
	add_child(wrapper)
	var scene: PackedScene = load("res://scenes/title.tscn")
	wrapper.add_child(scene.instantiate())
	for i in 20:
		await get_tree().process_frame
	await _capture("title")
	wrapper.queue_free()
	await get_tree().process_frame


func _shot_stage(stage_no: int, player_pos: Vector2, name: String) -> void:
	GameState.current_stage = stage_no
	GameState.score = stage_no * 1234
	var scene: PackedScene = load("res://scenes/stage.tscn")
	var stage := scene.instantiate()
	add_child(stage)
	await get_tree().physics_frame
	var player: Player = get_tree().get_first_node_in_group("player")
	if player != null:
		player.global_position = player_pos
	var wait_frames := 150 if stage_no == 3 else 45
	for i in wait_frames:
		await get_tree().physics_frame
	await _capture(name)
	if stage_no == 1:
		stage.overlay.show_pause()
		get_tree().paused = true
		await _capture("pause")
		get_tree().paused = false
		stage.overlay.dismiss()
		stage.clear_stage(false)
		await get_tree().process_frame
		await _capture("clear")
		get_tree().paused = false
	elif stage_no == 2:
		stage._on_player_died()
		await _capture("gameover")
		get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame


func _shot_ending() -> void:
	GameState.score = 54321
	GameState.best_score = 54321
	GameState.run_seconds = 402.0
	var wrapper := Control.new()
	wrapper.size = Vector2(960, 540)
	add_child(wrapper)
	var scene: PackedScene = load("res://scenes/ending.tscn")
	wrapper.add_child(scene.instantiate())
	for i in 20:
		await get_tree().process_frame
	await _capture("ending")
	wrapper.queue_free()
	await get_tree().process_frame
