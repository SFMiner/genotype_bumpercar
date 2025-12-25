extends Control
class_name HUD

@onready var coins_label: Label = %CoinsLabel
@onready var goal_label: Label = %GoalLabel
@onready var energy_bar: TextureProgressBar = %EnergyBar
@onready var health_bar: TextureProgressBar = %HealthBar
@onready var energy_value: Label = %EnergyValue
@onready var health_value: Label = %HealthValue

func _ready() -> void:
	GameManager.resources_changed.connect(_on_resources_changed)
	_on_resources_changed(GameManager.coins, GameManager.energy, GameManager.health, GameManager.goal_coins)

func _on_resources_changed(coins: int, energy: float, health: float, goal: int) -> void:
	coins_label.text = "🪙 %d" % coins
	goal_label.text = "Goal: %d" % goal

	energy_bar.value = energy
	energy_value.text = "%d" % int(round(energy))

	health_bar.value = health
	health_value.text = "%d" % int(round(health))
