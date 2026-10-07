extends Control
class_name MainMenu

const GAME_SCENE: String = "res://scenes/main/game.tscn"

func _ready() -> void:
	# Debug gate: GB_SHOT=<png> (+ GB_LEVEL=n) jumps straight into a level for screenshots.
	if OS.get_environment("GB_SHOT") != "":
		var level_text: String = OS.get_environment("GB_LEVEL")
		_start_level(int(level_text) if level_text.is_valid_int() else 1)

func _start_level(level: int) -> void:
	GameManager.reset_for_level(level)
	get_tree().change_scene_to_file.call_deferred(GAME_SCENE)

func _on_play_level2_pressed() -> void:
	_start_level(2)

func _on_play_endless_pressed() -> void:
	_start_level(LevelRules.FIRST_ENDLESS_LEVEL)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_play_level_1_pressed() -> void:
	_start_level(1)
