extends Control

# Drag ArcadeMode.tscn into this slot in the Inspector
@export var arcade_scene: PackedScene

@onready var continue_button: Button = %ContinueButton
@onready var menu_button: Button = %MenuButton

func _ready() -> void:
	hide()
	continue_button.pressed.connect(_on_continue)
	menu_button.pressed.connect(_on_menu)

func show_prompt() -> void:
	show()
	continue_button.grab_focus()

func _on_continue() -> void:
	UiAudio.play_click()
	GameManager.arcade_from_story = true
	GameManager.go_to_scene(arcade_scene.resource_path)

func _on_menu() -> void:
	UiAudio.play_click()
	GameManager.go_to_start_screen()
