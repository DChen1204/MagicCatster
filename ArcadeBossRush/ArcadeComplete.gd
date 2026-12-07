extends Control

@onready var sub_label: Label = %SubLabel
@onready var menu_button: Button = %MenuButton

func _ready() -> void:
	sub_label.text = "You cleared all %d fights!" % GameManager.arcade_fights.size()
	menu_button.pressed.connect(_on_menu_pressed)
	menu_button.grab_focus()

func _on_menu_pressed() -> void:
	UiAudio.play_click()
	GameManager.go_to_start_screen()
