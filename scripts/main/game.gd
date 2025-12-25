extends Node2D
class_name GameScene

@export var arena_radius: float = 360.0
@export var target_count: int = 12

@onready var player: PlayerCar = $World/PlayerCar
@onready var targets_container: Node2D = $World/Targets
@onready var hud: HUD = $UI/HUD
@onready var popup: TutorialPopup = $UI/TutorialPopup
@onready var end_round_popup: EndRoundPopup = $UI/EndRoundPopup
@onready var cheatsheet: CheatSheet = $UI/CheatSheet
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var status_label: Label = $UI/StatusLabel

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	Engine.time_scale = 1.0

	GameManager.request_popup.connect(_on_request_popup)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.round_ended.connect(_on_round_ended)
	end_round_popup.closed.connect(_on_end_round_popup_closed)

	_spawn_level_targets()

	status_label.text = ""
	$World/Camera2D.position = player.position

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
	var is_moving := player.linear_velocity.length() > 5.0
	GameManager.apply_energy_drain(is_moving, delta)

	# Simple zoom controls (keyboard); mouse wheel is optional in MVP.
	var cam: Camera2D = $World/Camera2D
	if Input.is_action_just_pressed("zoom_in"):
		cam.zoom = (cam.zoom * 0.9).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))
	if Input.is_action_just_pressed("zoom_out"):
		cam.zoom = (cam.zoom * 1.1).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))

func _on_request_popup(title: String, body: String) -> void:
	popup.open(title, body)

func _on_level_completed() -> void:
	status_label.text = "Level Complete! (Press ESC to pause, then Restart or Quit)"
	# For MVP, we just stop spawning and let player quit or restart.

func _on_game_over() -> void:
	status_label.text = "Out of Energy! Game Over. (Press ESC to pause, then Restart)"
	get_tree().paused = true

func _on_round_ended(score: float) -> void:
	end_round_popup.open(score)

func _on_end_round_popup_closed() -> void:
	GameManager.start_next_round()
	status_label.text = ""
	player.position = $World/Arena.position
	player.linear_velocity = Vector2.ZERO
	player.angular_velocity = 0.0
	_spawn_level_targets()

func _spawn_level_targets() -> void:
	# Clear any existing
	for c in targets_container.get_children():
		c.queue_free()

	var allowed_traits: Array[String] = []
	var max_coin_value := 0
	var tdata := TraitDataClass.new()
	match GameManager.mode:
		GameManager.Mode.TUTORIAL_LEVEL_1:
			allowed_traits = ["E", "D"]
			if GameManager.round_number >= 2:
				allowed_traits.append("L")
			if GameManager.round_number >= 3:
				allowed_traits.append("X")
			if GameManager.round_number >= 4:
				allowed_traits.append("T")
			target_count = 10
		GameManager.Mode.TUTORIAL_LEVEL_2:
			allowed_traits = ["E", "D", "L", "H"]
			target_count = 14
		GameManager.Mode.ENDLESS:
			allowed_traits = ["E", "D", "H"]
			if GameManager.round_number >= 2:
				allowed_traits.append("L")
			if GameManager.round_number >= 3:
				allowed_traits.append("X")
			if GameManager.round_number >= 4:
				allowed_traits.append("T")
			target_count = 15

	for i in range(target_count):
		var t := preload("res://scenes/targets/target.tscn").instantiate() as TargetBubble
		t.position = _random_point_in_arena(0.8)
		t.linear_velocity = _random_velocity(120.0)
		var genotype := _random_genotype_for_traits(allowed_traits)
		t.set_genotype(genotype)
		var effects := tdata.get_effects_for_genotype(genotype)
		if effects.has("coins"):
			max_coin_value += int(effects["coins"])
		t.collected.connect(_on_target_collected.bind(t))
		targets_container.add_child(t)
	GameManager.begin_round(max_coin_value)

func _on_target_collected(genotype: String, target_node: TargetBubble) -> void:
	GameManager.apply_effect_from_genotype(genotype)

	if GameManager.mode == GameManager.Mode.ENDLESS:
		# Respawn elsewhere after a short delay
		target_node.position = _random_point_in_arena(0.85)
		target_node.linear_velocity = _random_velocity(140.0)
		target_node.set_genotype(_random_genotype_for_traits(["E","D","L","H"]))
	else:
		target_node.queue_free()

func _random_point_in_arena(radius_factor: float) -> Vector2:
	var r := arena_radius * radius_factor * sqrt(rng.randf())
	var theta := rng.randf_range(0.0, TAU)
	return $World/Arena.position + Vector2(cos(theta), sin(theta)) * r

func _random_velocity(max_speed: float) -> Vector2:
	var speed := rng.randf_range(0.0, max_speed)
	var theta := rng.randf_range(0.0, TAU)
	return Vector2(cos(theta), sin(theta)) * speed

func _random_genotype_for_traits(traits: Array[String]) -> String:
	var trait_key := traits[rng.randi_range(0, traits.size() - 1)]
	# Weight heterozygotes 50%, homo dominant 25%, homo recessive 25
	var roll := rng.randf()
	var upper := trait_key
	var lower := trait_key.to_lower()

	if roll < 0.25:
		return upper + upper
	elif roll < 0.75:
		# Randomize order a bit (Ee vs eE)
		return (upper + lower) if rng.randf() < 0.5 else (lower + upper)
	else:
		return lower + lower
