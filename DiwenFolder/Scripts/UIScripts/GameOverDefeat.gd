extends Control

# This script is to control the game over music.

# Victory Music
@onready var victory_music: AudioStreamPlayer = $VictoryMusic

# Defeat Music
@onready var defeat_music: AudioStreamPlayer = $DefeatMusic

# The battle music to stop when the fight ends (assign in the Inspector)
@export var battle_music: AudioStreamPlayer

# Only set in the final story fight: the "more enemies" prompt
@export var story_prompt: Control

func _ready():
	# Make itself invisible at the start of the game
	self.hide()
	
	# Sign up for the game_over event from GameManager
	GameManager.game_over.connect(_on_game_over)
	
	# Call _on_restart() when the restart button is pressed
	get_node("RestartButton").pressed.connect(_on_restart)
	
	# Register itself with the GameManager (makes sure it loads)
	GameManager.register_game_over_screen(self)
	print("Game Over Music Controller registered!")

# How long to let the win sound play before the next arcade fight loads
const ARCADE_WIN_DELAY: float = 2.0

func _on_game_over(victor: String):
	# Stop the battle music when the fight ends
	if battle_music:
		battle_music.stop()
		
	if victor == "Player":
		# Story mode: see AttackChoicePopup
		victory_music.play()
		if GameManager.arcade_mode:
			# Arcade mode: no popup, go straight to the next fight
			await get_tree().create_timer(ARCADE_WIN_DELAY).timeout
			GameManager.arcade_fight_won()
		elif story_prompt != null:
			# Final story fight: offer to continue into arcade
			await get_tree().create_timer(ARCADE_WIN_DELAY).timeout
			story_prompt.show_prompt()
	else:
		defeat_music.play()
		self.show()
	
# Notify the GameManager to reset the game
func _on_restart():
	self.hide()
	GameManager.reset_game()
	if battle_music:
		battle_music.play()
	
