extends Control
class_name MainMenu

func _ready() -> void:
	# Default to Level 1 tutorial.
	pass


func _on_play_level2_pressed() -> void:
	GameManager.reset_for_mode(GameManager.Mode.TUTORIAL_LEVEL_2)
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")

func _on_play_endless_pressed() -> void:
	GameManager.reset_for_mode(GameManager.Mode.ENDLESS)
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_play_level_1_pressed() -> void:
	print ("main_menu._on_play_level1_pressed() called")
	GameManager.reset_for_mode(GameManager.Mode.TUTORIAL_LEVEL_1)
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")
