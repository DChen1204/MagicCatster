extends Control

@export var scroll_speed: float = 60.0

@onready var content: Label = %Content
@onready var back_button: Button = %BackButton

func _ready() -> void:
	content.custom_minimum_size.x = size.x - 200.0
	content.position = Vector2(100.0, size.y)
	back_button.pressed.connect(_on_back_pressed)
	back_button.grab_focus()

func _process(delta: float) -> void:
	content.position.y -= scroll_speed * delta
	# Stop once the text has scrolled off the top
	if content.position.y + content.size.y < 0.0:
		_on_back_pressed()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	GameManager.go_to_start_screen()
