extends Control
class_name TutorialPopup

@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel

var _is_open: bool = false
var _paused_by_popup: bool = false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	set_process_unhandled_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func open(title: String, body: String) -> void:
	title_label.text = title
	body_label.text = body + "\n\nPress SPACE or click to continue."
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not _is_open:
		_is_open = true
		set_process_unhandled_input(true)
		if not get_tree().paused:
			get_tree().paused = true
			_paused_by_popup = true

func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_open:
		_is_open = false
		set_process_unhandled_input(false)
		if _paused_by_popup:
			get_tree().paused = false
			_paused_by_popup = false

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("confirm_popup"):
		close()

func _gui_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("confirm_popup"):
		close()
