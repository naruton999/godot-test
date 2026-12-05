extends Node
## Global run state: score, stage progression, input map and best-score save.
## The autoload is always processing so it can react while the tree is paused.

const STAGE_COUNT := 3
const TITLE_SCENE := "res://scenes/title.tscn"
const STAGE_SCENE := "res://scenes/stage.tscn"
const ENDING_SCENE := "res://scenes/ending.tscn"
const SAVE_PATH := "user://save.cfg"

var current_stage := 1
var score := 0
var best_score := 0
var stage_start_score := 0
var run_seconds := 0.0
var _run_started_ms := 0
var _last_save_score := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_setup_input()
	_load_best()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		AudioManager.toggle_mute()
		get_viewport().set_input_as_handled()


func _setup_input() -> void:
	_bind("move_left", [KEY_LEFT, KEY_A])
	_bind("move_right", [KEY_RIGHT, KEY_D])
	_bind("jump", [KEY_SPACE, KEY_Z])
	_bind("shoot", [KEY_X, KEY_J])
	_bind("confirm", [KEY_ENTER, KEY_KP_ENTER])
	_bind("pause", [KEY_ESCAPE])
	_bind("retry", [KEY_R])
	_bind("title", [KEY_Q])


func _bind(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


# --- Run flow -------------------------------------------------------------

func start_new_game() -> void:
	score = 0
	current_stage = 1
	stage_start_score = 0
	run_seconds = 0.0
	_run_started_ms = Time.get_ticks_msec()
	_goto_stage()


func retry_stage() -> void:
	score = stage_start_score
	_goto_stage()


func next_stage() -> void:
	if current_stage < STAGE_COUNT:
		current_stage += 1
		stage_start_score = score
		_goto_stage()
	else:
		finish_game()


func save_best() -> void:
	_save_best()


func finish_game() -> void:
	run_seconds = _elapsed_seconds()
	_save_best()
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_SCENE)


func go_title() -> void:
	_save_best()
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


func _goto_stage() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(STAGE_SCENE)


# --- Score ---------------------------------------------------------------

func add_score(amount: int) -> void:
	score += amount
	if score > best_score:
		best_score = score


func stage_elapsed_text() -> String:
	var total := int(_elapsed_seconds())
	var minutes := total / 60
	var seconds := total % 60
	return "%02d:%02d" % [minutes, seconds]


func _elapsed_seconds() -> float:
	if _run_started_ms <= 0:
		return 0.0
	return (Time.get_ticks_msec() - _run_started_ms) / 1000.0


# --- Save ----------------------------------------------------------------

func _load_best() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("score", "best", 0))


func _save_best() -> void:
	best_score = max(best_score, score)
	if best_score == _last_save_score:
		return
	_last_save_score = best_score
	var config := ConfigFile.new()
	config.set_value("score", "best", best_score)
	config.save(SAVE_PATH)
