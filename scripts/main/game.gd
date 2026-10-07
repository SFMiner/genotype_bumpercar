extends Node2D
class_name GameScene

const TARGET_SCENE: PackedScene = preload("res://scenes/targets/target.tscn")
const BUMPER_SCENE: PackedScene = preload("res://scenes/arena/bumper.tscn")
const PLAYER_CLEAR_RADIUS: float = 90.0
const BUMPER_CLEAR_RADIUS: float = 60.0
const GAME_OVER_RESTART_DELAY: float = 2.0
const SHOT_DELAY: float = 2.0
## Slightly zoomed out and nudged down so the whole arena sits below the HUD bar.
const DEFAULT_ZOOM: float = 0.88
const CAMERA_Y_OFFSET: float = -36.0

@export var arena_radius: float = 360.0

@onready var player: PlayerCar = $World/PlayerCar
@onready var arena: Node2D = $World/Arena
@onready var targets_container: Node2D = $World/Targets
@onready var hud: HUD = $UI/HUD
@onready var popup: TutorialPopup = $UI/TutorialPopup
@onready var end_round_popup: EndRoundPopup = $UI/EndRoundPopup
@onready var cheatsheet: CheatSheet = $UI/CheatSheet
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var status_label: Label = $UI/StatusLabel

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _config: Dictionary = {}
var _traits: Array[String] = []
var _bumpers: Array[Node2D] = []
var _alive_targets: int = 0
var _wanted_targets: int = 0
var _pending_spawns: int = 0
var _serial: int = 0 ## bumps each level start so stale timers can tell they are out of date
var _level_won: bool = false
var _owns_pause: bool = false

# === LIFECYCLE ===
func _ready() -> void:
	rng.randomize()
	Engine.time_scale = 1.0

	GameManager.request_popup.connect(_on_request_popup)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.round_ended.connect(_on_round_ended)
	end_round_popup.closed.connect(_on_end_round_popup_closed)
	# The end-of-level popup must stay clickable while the tree is paused behind it.
	end_round_popup.process_mode = Node.PROCESS_MODE_ALWAYS

	_start_level()
	var cam: Camera2D = $World/Camera2D
	cam.zoom = Vector2(DEFAULT_ZOOM, DEFAULT_ZOOM)
	cam.position = arena.position + Vector2(0.0, CAMERA_Y_OFFSET)

	if OS.get_environment("GB_SHOT") != "":
		_capture_and_quit(OS.get_environment("GB_SHOT"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_menu.visible:
			pause_menu.close()
		else:
			pause_menu.open()
		return

	if event.is_action_pressed("toggle_cheatsheet"):
		cheatsheet.toggle()
		return
	if event.is_action_pressed("end_round"):
		GameManager.end_round()
		return

func _physics_process(delta: float) -> void:
	# Energy drain runs during gameplay (not paused)
	var is_moving: bool = player.linear_velocity.length() > 5.0
	GameManager.apply_energy_drain(is_moving, delta)

	# Simple zoom controls (keyboard); mouse wheel is optional in MVP.
	var cam: Camera2D = $World/Camera2D
	if Input.is_action_just_pressed("zoom_in"):
		cam.zoom = (cam.zoom * 0.9).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))
	if Input.is_action_just_pressed("zoom_out"):
		cam.zoom = (cam.zoom * 1.1).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))

# === LEVEL FLOW ===
func _on_request_popup(title: String, body: String) -> void:
	popup.open(title, body)

func _on_level_completed() -> void:
	_level_won = true
	GameManager.end_round()

func _on_round_ended(score: float) -> void:
	if _level_won:
		end_round_popup.open(score, "Level %d complete!" % GameManager.level, "NEXT LEVEL")
	else:
		end_round_popup.open(score)
	if not get_tree().paused:
		get_tree().paused = true
		_owns_pause = true

func _on_end_round_popup_closed() -> void:
	if _owns_pause:
		get_tree().paused = false
		_owns_pause = false
	if _level_won:
		GameManager.advance_level()
	else:
		GameManager.restart_level()
	_start_level()

func _on_game_over() -> void:
	status_label.text = "Out of Energy! Restarting Level %d..." % GameManager.level
	var serial: int = _serial
	get_tree().create_timer(GAME_OVER_RESTART_DELAY).timeout.connect(_restart_after_loss.bind(serial))

func _restart_after_loss(serial: int) -> void:
	if serial != _serial:
		return # player already restarted some other way
	GameManager.restart_level()
	_start_level()

## Builds the current GameManager.level: bumpers, targets, player position.
func _start_level() -> void:
	_serial += 1
	_level_won = false
	_pending_spawns = 0
	_alive_targets = 0
	status_label.text = ""
	_config = LevelRules.get_config(GameManager.level)
	_traits.assign(_config["traits"])

	for c: Node in targets_container.get_children():
		targets_container.remove_child(c)
		c.queue_free()
	_build_bumpers()

	player.position = arena.position
	player.linear_velocity = Vector2.ZERO
	player.angular_velocity = 0.0

	var count: int = LevelRules.roll_target_count(_config, rng)
	_wanted_targets = count
	var genotypes: Array[String] = LevelRules.draw_level_genotypes(_config, count, rng)
	var max_coin_value: int = 0
	var data: TraitDataClass = TraitDataClass.new()
	for g: String in genotypes:
		var t: TargetBubble = _make_target(g)
		t.position = _free_spot_in_arena()
		t.linear_velocity = LevelRules.random_velocity(LevelRules.INITIAL_MAX_SPEED, rng)
		targets_container.add_child(t)
		max_coin_value += int(data.get_effects_for_genotype(g).get("coins", 0))
	data.free()
	if bool(_config["endless"]):
		max_coin_value = int(_config["goal_coins"])
	GameManager.begin_round(max_coin_value)

func _build_bumpers() -> void:
	for b: Node2D in _bumpers:
		arena.remove_child(b)
		b.queue_free()
	_bumpers.clear()
	var positions: Array[Vector2] = []
	positions.assign(_config["bumper_positions"])
	for p: Vector2 in positions:
		var b: Node2D = BUMPER_SCENE.instantiate() as Node2D
		b.position = p
		arena.add_child(b)
		_bumpers.append(b)

# === TARGETS ===
func _make_target(genotype: String) -> TargetBubble:
	var t: TargetBubble = TARGET_SCENE.instantiate() as TargetBubble
	t.set_genotype(genotype)
	t.collected.connect(_on_target_collected.bind(t))
	_alive_targets += 1
	return t

func _on_target_collected(genotype: String, target_node: TargetBubble) -> void:
	if not GameManager.round_active or target_node.is_queued_for_deletion():
		return
	target_node.queue_free()
	_alive_targets -= 1
	GameManager.apply_effect_from_genotype(genotype)

	if not GameManager.round_active:
		return # that hit finished the level
	if bool(_config["endless"]):
		_pending_spawns += 1
		get_tree().create_timer(float(_config["respawn_delay"]), false).timeout.connect(_on_spawn_timer.bind(_serial))
	elif _alive_targets <= 0 and GameManager.coins < GameManager.goal_coins:
		# Arena cleared without reaching the goal (coins were spent on repairs): replay.
		_on_game_over_arena_cleared()

func _on_game_over_arena_cleared() -> void:
	GameManager.round_active = false
	status_label.text = "Arena cleared but goal not reached. Restarting Level %d..." % GameManager.level
	var serial: int = _serial
	get_tree().create_timer(GAME_OVER_RESTART_DELAY).timeout.connect(_restart_after_loss.bind(serial))

func _on_spawn_timer(serial: int) -> void:
	if serial != _serial:
		return
	_pending_spawns -= 1
	if not GameManager.round_active:
		return
	if not LevelRules.can_spawn_more(_alive_targets, _wanted_targets):
		return
	_spawn_edge_target()

func _spawn_edge_target() -> void:
	var center: Vector2 = arena.position
	var pos: Vector2 = LevelRules.edge_spawn_position(center, arena_radius, rng)
	for attempt: int in range(8):
		if pos.distance_to(player.position) > PLAYER_CLEAR_RADIUS:
			break
		pos = LevelRules.edge_spawn_position(center, arena_radius, rng)
	var t: TargetBubble = _make_target(LevelRules.draw_genotype(_traits, rng))
	t.position = pos
	t.linear_velocity = LevelRules.inward_velocity(pos, center, rng)
	targets_container.add_child(t)

## Random arena point away from the player start and the bumpers.
func _free_spot_in_arena() -> Vector2:
	var pos: Vector2 = Vector2.ZERO
	for attempt: int in range(30):
		pos = LevelRules.random_point_in_circle(arena.position, arena_radius, 0.8, rng)
		if pos.distance_to(player.position) < PLAYER_CLEAR_RADIUS:
			continue
		var clear: bool = true
		for b: Node2D in _bumpers:
			if pos.distance_to(b.global_position) < BUMPER_CLEAR_RADIUS:
				clear = false
		if clear:
			break
	return pos

# === DEBUG SCREENSHOT GATE ===
## GB_SHOT=<png path> saves a viewport screenshot after a short run, then quits.
func _capture_and_quit(path: String) -> void:
	await get_tree().create_timer(SHOT_DELAY).timeout
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit(0)
