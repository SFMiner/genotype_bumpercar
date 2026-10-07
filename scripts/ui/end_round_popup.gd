extends Control
class_name EndRoundPopup

signal closed

@onready var round_over: Label = %RoundOver
@onready var star1: Sprite2D = %Star1
@onready var star2: Sprite2D = %Star2
@onready var star3: Sprite2D = %Star3

var _is_open: bool = false

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_unhandled_input(false)


func open(score: float, title: String = "Round Over!", button_text: String = "CLOSE") -> void:
	_is_open = true
	round_over.text = title
	$Panel/CloseButton.text = button_text
	star1.modulate= Color(0.147,0.147,0.147)
	star2.modulate= Color(0.147,0.147,0.147)
	star3.modulate= Color(0.147,0.147,0.147)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if score > 0.3:
		star1.modulate= Color(1.0,1.0,1.0)
	if score > 0.5:
		star2.modulate= Color(1.0,1.0,1.0)
	if score > 0.8:
		star3.modulate= Color(1.0,1.0,1.0)
			
			
		

func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_open:
		_is_open = false
		set_process_unhandled_input(false)
	emit_signal("closed")


func _on_close_button_pressed() -> void:
	close() # Replace with function body.
