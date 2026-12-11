extends Control

# The first fight, loaded when the player presses Start
@export var first_scene: PackedScene
# The arcade loadout screen, loaded when the player presses Arcade Mode
@export var arcade_scene: PackedScene
# Credits for contributions for the game
@export var credits_scene: PackedScene

@onready var start_button: Button = $Center/VBox/StartButton
@onready var arcade_button: Button = $Center/VBox/ArcadeButton
@onready var credits_button: Button = $Center/VBox/CreditsButton

func _ready() -> void:
	GameManager.reset_run_state()
	start_button.pressed.connect(_on_start_pressed)
	arcade_button.pressed.connect(_on_arcade_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	
	# Lets Enter or Space press Start
	start_button.grab_focus()
	print("Start Screen Initialized")

func _on_start_pressed() -> void:
	UiAudio.play_click()
	GameManager.start_new_game(first_scene.resource_path)
	
func _on_arcade_pressed() -> void:
	UiAudio.play_click()
	GameManager.go_to_scene(arcade_scene.resource_path)
	
func _on_credits_pressed() -> void:
	UiAudio.play_click()
	GameManager.go_to_scene(credits_scene.resource_path)
