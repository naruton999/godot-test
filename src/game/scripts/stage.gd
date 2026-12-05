extends Node2D
## Builds a stage from its ASCII level file and runs the game loop.

const TILE := 32
const STAGE_NAMES := ["", "RUINED WALL", "CRYO CORE", "CENTRAL SPIRE"]

var stage_no := 1
var level_w := 0
var level_h := 0
var grid: Array[String] = []

var player: Player
var boss: Boss
var hud: HUD
var overlay: StageOverlay

var state := "play"  # play / boss_dead / clear / over
var _boss_music_started := false

var _solid_color := Color(0.09, 0.07, 0.16)
var _inner_color := Color(0.11, 0.08, 0.19)
var _edge_color := Color(1.0, 0.36, 0.78)
var _bg: StageBackground


func _ready() -> void:
	stage_no = GameState.current_stage
	_configure_palette()
	if not _load_level():
		return
	_build_background()
	_build_terrain()
	_spawn_entities()
	_build_ui()
	AudioManager.play_bgm("stage%d" % stage_no)
	queue_redraw()


func _load_level() -> bool:
	var path := "res://levels/stage%d.txt" % stage_no
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Level file missing: %s" % path)
		return false
	var lines := text.split("\n", false)
	for raw in lines:
		var line := raw.trim_suffix("\r")
		grid.append(line)
		level_h += 1
		level_w = maxi(level_w, line.length())
	for i in grid.size():
		while grid[i].length() < level_w:
			grid[i] += " "
	return level_w > 0


func _configure_palette() -> void:
	match stage_no:
		2:
			_solid_color = Color(0.04, 0.11, 0.16)
			_inner_color = Color(0.06, 0.15, 0.21)
			_edge_color = Color(0.4, 1.0, 1.0)
		3:
			_solid_color = Color(0.12, 0.05, 0.07)
			_inner_color = Color(0.17, 0.07, 0.08)
			_edge_color = Color(1.0, 0.55, 0.25)
		_:
			_solid_color = Color(0.09, 0.07, 0.16)
			_inner_color = Color(0.11, 0.08, 0.19)
			_edge_color = Color(1.0, 0.36, 0.78)


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Background"
	layer.layer = -10
	add_child(layer)
	_bg = StageBackground.new()
	_bg.setup(stage_no, null, float(level_w * TILE))
	layer.add_child(_bg)


func _build_terrain() -> void:
	var terrain := StaticBody2D.new()
	terrain.name = "Terrain"
	terrain.collision_layer = 1
	terrain.collision_mask = 0
	add_child(terrain)

	for y in level_h:
		var x := 0
		while x < level_w:
			var c: String = grid[y][x]
			if c != "#" and c != "=":
				x += 1
				continue
			var start := x
			while x < level_w and grid[y][x] == c:
				x += 1
			var run := x - start
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			if c == "#":
				rect.size = Vector2(run * TILE, TILE)
				shape.position = Vector2((start + run * 0.5) * TILE, (y + 0.5) * TILE)
			else:
				rect.size = Vector2(run * TILE, 8)
				shape.position = Vector2((start + run * 0.5) * TILE, y * TILE + 4.0)
				shape.one_way_collision = true
			shape.shape = rect
			terrain.add_child(shape)


func _spawn_entities() -> void:
	var player_spawn := Vector2(3.0 * TILE, 13.0 * TILE)
	var found_player := false

	for y in level_h:
		for x in level_w:
			var c: String = grid[y][x]
			if c == " " or c == "#" or c == "=":
				continue
			var pos := Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			match c:
				"P":
					player_spawn = pos
					found_player = true
				"S":
					_spawn_pickup(pos, "star")
				"H":
					_spawn_pickup(pos, "heal")
				"E":
					var walker := Walker.new()
					walker.position = pos
					add_child(walker)
				"F":
					var drone := Drone.new()
					drone.position = pos
					add_child(drone)
				"T":
					var turret := Turret.new()
					turret.position = pos
					add_child(turret)
				"^":
					var hazard := Hazard.new()
					hazard.position = pos
					add_child(hazard)
				"M":
					var mover := MovingPlatform.new()
					mover.setup(pos, Vector2.RIGHT, 64.0, 1.1, 72.0)
					add_child(mover)
				"G":
					var goal := Goal.new()
					goal.position = pos
					goal.reached.connect(_on_goal_reached)
					add_child(goal)
				"B":
					boss = Boss.new()
					boss.setup(pos, 56.0 * TILE, (level_w - 2.0) * TILE)
					boss.defeated.connect(_on_boss_defeated)
					add_child(boss)

	player = Player.new()
	player.position = player_spawn
	add_child(player)
	player.set_camera_limits(Vector2(level_w * TILE, level_h * TILE))
	player.died.connect(_on_player_died)
	if _bg != null:
		_bg.camera = player.get_node("Camera")

	if not found_player:
		push_warning("No P marker in stage %d; using default spawn." % stage_no)


func _spawn_pickup(pos: Vector2, kind: String) -> void:
	var pickup := Pickup.new()
	pickup.setup(kind)
	pickup.position = pos
	add_child(pickup)


func _build_ui() -> void:
	hud = HUD.new()
	add_child(hud)
	hud.setup(player, boss, stage_no, STAGE_NAMES[stage_no])
	hud.show_banner("STAGE %d   %s" % [stage_no, STAGE_NAMES[stage_no]], 2.4)

	overlay = StageOverlay.new()
	add_child(overlay)
	overlay.resume_requested.connect(_resume)
	overlay.retry_requested.connect(_retry)
	overlay.title_requested.connect(_to_title)
	overlay.next_requested.connect(_advance)


func _process(_delta: float) -> void:
	if state != "play":
		return
	if player != null and is_instance_valid(player) and not player.is_dead:
		if player.global_position.y > level_h * TILE + 90.0:
			player.respawn_after_fall()

	if stage_no == 3 and boss != null and is_instance_valid(boss) and not _boss_music_started and player != null:
		if player.global_position.x > boss.position.x - 560.0:
			_boss_music_started = true
			boss.activate()
			AudioManager.play_bgm("boss")
			hud.show_banner("WARDEN CORE", 1.8)


func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and event.is_action_pressed("pause"):
		if player != null and not player.is_dead:
			_pause()
			get_viewport().set_input_as_handled()


func _pause() -> void:
	overlay.show_pause()
	get_tree().paused = true


func _resume() -> void:
	overlay.dismiss()
	get_tree().paused = false


func _retry() -> void:
	get_tree().paused = false
	GameState.retry_stage()


func _to_title() -> void:
	get_tree().paused = false
	GameState.go_title()


func _advance() -> void:
	get_tree().paused = false
	if stage_no >= 3:
		GameState.finish_game()
	else:
		GameState.next_stage()


func _on_goal_reached() -> void:
	clear_stage(false)


func _on_boss_defeated() -> void:
	if state != "play":
		return
	state = "boss_dead"
	if player != null:
		player.set_active(false)
	AudioManager.stop_bgm()
	AudioManager.play_sfx("clear")
	hud.show_banner("CORE SILENCED", 1.4)
	await get_tree().create_timer(2.0, true).timeout
	clear_stage(true)


func _on_player_died() -> void:
	if state != "play":
		return
	state = "over"
	GameState.save_best()
	AudioManager.stop_bgm()
	AudioManager.play_sfx("gameover")
	overlay.show_gameover(GameState.score)
	get_tree().paused = true


func clear_stage(victory: bool) -> void:
	if state != "play" and state != "boss_dead":
		return
	state = "clear"
	if player != null:
		player.set_active(false)
	var repair_bonus := player.hp * 500 if player != null else 0
	var clear_bonus := 1000
	GameState.add_score(clear_bonus + repair_bonus)
	GameState.save_best()
	AudioManager.stop_bgm()
	AudioManager.play_sfx("clear")
	overlay.show_clear(victory, GameState.score, clear_bonus, player.hp if player != null else 0)
	get_tree().paused = true


func _draw() -> void:
	for y in level_h:
		var line: String = grid[y]
		for x in line.length():
			var c := line[x]
			if c == "#":
				draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), _solid_color)
				draw_rect(Rect2(x * TILE + 2, y * TILE + 2, TILE - 4, TILE - 4), _inner_color)
				var above := " "
				if y > 0:
					above = grid[y - 1][x]
				if above != "#":
					draw_rect(Rect2(x * TILE, y * TILE, TILE, 4), _edge_color)
					draw_rect(Rect2(x * TILE, y * TILE + 4, TILE, 1), Color(_edge_color.r, _edge_color.g, _edge_color.b, 0.25))
			elif c == "=":
				draw_rect(Rect2(x * TILE, y * TILE, TILE, 8), Color(0.08, 0.12, 0.2))
				draw_rect(Rect2(x * TILE, y * TILE, TILE, 3), _edge_color)
