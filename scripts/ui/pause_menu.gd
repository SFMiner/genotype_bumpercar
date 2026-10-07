extends Control
class_name PauseMenu

@onready var repair_cost_label: Label = %RepairCostLabel
@onready var repair_button: Button = %RepairButton

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	set_process_unhandled_input(false)
	GameManager.resources_changed.connect(_on_resources_changed)
	_on_resources_changed(GameManager.coins, GameManager.energy, GameManager.health, GameManager.goal_coins)

func open() -> void:
	visible = true
	set_process_unhandled_input(true)
	get_tree().paused = true

func close() -> void:
	visible = false
	set_process_unhandled_input(false)
	get_tree().paused = false

func _on_resources_changed(_c: int, _e: float, h: float, _g: int) -> void:
	var cost := GameManager.get_repair_cost()
	repair_cost_label.text = "Repair cost: %d coins (Health: %d/100)" % [cost, int(round(h))]
	repair_button.disabled = not GameManager.can_afford_repair()

func _on_resume_pressed() -> void:
	close()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	GameManager.restart_level()
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")

func _on_repair_pressed() -> void:
	GameManager.repair_to_full()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
