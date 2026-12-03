extends Node

# This manages the party system of the game.

# Portraits of the party members
@onready var goldfish_portrait: TextureRect = get_node("GoldfishPortrait")
@onready var turtle_portrait: TextureRect = get_node("TurtlePortrait")
@onready var canary_portrait: TextureRect = get_node("CanaryPortrait")

# Combat pics of the party members
@onready var goldfish_combat_pic: TextureRect = get_node("GoldfishCombatPic")
@onready var turtle_combat_pic: TextureRect = get_node("TurtleCombatPic")
@onready var canary_combat_pic: TextureRect = get_node("CanaryCombatPic")

func _ready() -> void:
	
	# Register with the Game Manager
	GameManager.register_party_manager(self)
	print("Party Manager registered.")
	
	# Show level-appropriate party members
	show_portraits()
	
	# Hide the combat pics
	hide_combat_pics()

func reset():
	show_portraits()
	hide_combat_pics()
	call_goldfish()
	call_turtle()
	call_canary()
	print("Party Manager reset.")

func show_portraits():
	if get_tree().get_current_scene().scene_file_path == "res://DiwenFolder/Scenes/Scene2.tscn":
		goldfish_portrait.hide()
		turtle_portrait.hide()
		canary_portrait.hide()
	elif get_tree().get_current_scene().scene_file_path == "res://DiwenFolder/Scenes/Scene3.tscn":
		goldfish_portrait.show()
		turtle_portrait.hide()
		canary_portrait.hide()
	elif get_tree().get_current_scene().scene_file_path == "res://DiwenFolder/Scenes/Scene4.tscn":
		goldfish_portrait.show()
		turtle_portrait.show()
		canary_portrait.hide()
	else:
		goldfish_portrait.show()
		turtle_portrait.show()
		canary_portrait.show()
		
func hide_combat_pics():
	goldfish_combat_pic.hide()
	turtle_combat_pic.hide()
	canary_combat_pic.hide()
	
	
func shake_goldfish():
	goldfish_combat_pic.show()
	Character.shake_rect(goldfish_combat_pic, 200)
	await get_tree().create_timer(2.0).timeout
	goldfish_combat_pic.hide()
func shake_turtle():
	turtle_combat_pic.show()
	Character.shake_rect(turtle_combat_pic, 200)
	await get_tree().create_timer(2.0).timeout
	turtle_combat_pic.hide()
func shake_canary():
	canary_combat_pic.show()
	Character.shake_rect(canary_combat_pic, 200)
	await get_tree().create_timer(2.0).timeout
	canary_combat_pic.hide()
	
func call_goldfish():
	if (GameManager.player.hydro_cleanse == true and GameManager.player.hydro_cleanse_on_cooldown == true) or (GameManager.player.hydro_purify == true and GameManager.player.hydro_purify_on_cooldown == true):
		darken_portrait(goldfish_portrait)
	elif (GameManager.player.hydro_cleanse == true and GameManager.player.hydro_cleanse_on_cooldown == false) or (GameManager.player.hydro_purify == true and GameManager.player.hydro_purify_on_cooldown == false):
		brighten_portrait(goldfish_portrait)
	
func call_turtle():
	if (GameManager.player.earth_shield_unlocked == true and GameManager.player.earth_shield_on_cooldown == true) or (GameManager.player.earth_dust_unlocked == true and GameManager.player.earth_dust_on_cooldown == true):
		darken_portrait(turtle_portrait)
	elif (GameManager.player.earth_shield_unlocked == true and GameManager.player.earth_shield_on_cooldown == false) or (GameManager.player.earth_dust_unlocked == true and GameManager.player.earth_dust_on_cooldown == false):
		brighten_portrait(turtle_portrait)
		
func call_canary():
	if (GameManager.player.canary_song_unlocked == true and GameManager.player.canary_song_on_cooldown == true) or (GameManager.player.canary_nova_unlocked == true and GameManager.player.canary_nova_on_cooldown == true):
		darken_portrait(canary_portrait)
	elif (GameManager.player.canary_song_unlocked == true and GameManager.player.canary_song_on_cooldown == false) or (GameManager.player.canary_nova_unlocked == true and GameManager.player.canary_nova_on_cooldown == false):
		brighten_portrait(canary_portrait)

func undim_party():
	call_goldfish()
	call_turtle()
	call_canary()
func dim_party():
	darken_portrait(goldfish_portrait)
	darken_portrait(turtle_portrait)
	darken_portrait(canary_portrait)

func darken_portrait(portrait: TextureRect):
	portrait.modulate = Color(0.5, 0.5, 0.5)
func brighten_portrait(portrait: TextureRect):
	portrait.modulate = Color(1.0, 1.0, 1.0)
	
	
	
