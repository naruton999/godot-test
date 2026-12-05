class_name StageOverlay
extends CanvasLayer
## Pause, game-over and stage-clear screens.

signal resume_requested
signal retry_requested
signal title_requested
signal next_requested

var mode := ""

var _title: Label
var _body: Label
var _hint: Label


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(960, 540)
	dim.color = Color(0.01, 0.01, 0.03, 0.76)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var line := ColorRect.new()
	line.position = Vector2(360, 206)
	line.size = Vector2(240, 3)
	line.color = Color(1.0, 0.35, 0.72, 0.9)
	add_child(line)

	_title = _label("", 52, Vector2(0, 126), Vector2(960, 76), Color(1.0, 0.45, 0.8))
	_body = _label("", 22, Vector2(120, 240), Vector2(720, 190), Color(0.88, 0.94, 1.0))
	_hint = _label("", 15, Vector2(0, 470), Vector2(960, 28), Color(0.55, 0.62, 0.75))


func _label(text: String, font_size: int, pos: Vector2, box: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	label.add_theme_constant_override("outline_size", max(3, int(font_size / 6.0)))
	add_child(label)
	return label


func show_pause() -> void:
	mode = "pause"
	_title.text = "PAUSED"
	_body.text = "ENTER / ESC     RESUME\n\nR     RETRY STAGE\n\nQ     TITLE"
	_hint.text = "M  MUTE"
	_display()


func show_gameover(final_score: int) -> void:
	mode = "gameover"
	_title.text = "GAME OVER"
	_body.text = "SCORE   %06d\n\nENTER     RETRY STAGE\n\nESC     TITLE" % final_score
	_hint.text = "THE STARS ARE STILL WAITING"
	_display()


func show_clear(victory: bool, final_score: int, bonus: int, hp: int) -> void:
	mode = "clear"
	_title.text = "MISSION COMPLETE" if victory else "STAGE CLEAR"
	if victory:
		_body.text = "SCORE   %06d\nCLEAR BONUS   +%d\nREPAIR BONUS   +%d\n\nPRESS ENTER" % [final_score, bonus, hp * 500]
	else:
		_body.text = "SCORE   %06d\nCLEAR BONUS   +%d\nREPAIR BONUS   +%d\n\nPRESS ENTER FOR NEXT STAGE" % [final_score, bonus, hp * 500]
	_hint.text = ""
	_display()


func _display() -> void:
	visible = true


func dismiss() -> void:
	visible = false
	mode = ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	match mode:
		"pause":
			if event.is_action_pressed("pause") or event.is_action_pressed("confirm"):
				_consume()
				resume_requested.emit()
			elif event.is_action_pressed("retry"):
				_consume()
				retry_requested.emit()
			elif event.is_action_pressed("title"):
				_consume()
				title_requested.emit()
		"gameover":
			if event.is_action_pressed("confirm"):
				_consume()
				retry_requested.emit()
			elif event.is_action_pressed("pause"):
				_consume()
				title_requested.emit()
		"clear":
			if event.is_action_pressed("confirm"):
				_consume()
				next_requested.emit()


func _consume() -> void:
	get_viewport().set_input_as_handled()
	AudioManager.play_sfx("menu")
