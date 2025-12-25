extends Control
class_name CheatSheet

func _ready() -> void:
	visible = false

func toggle() -> void:
	visible = not visible
