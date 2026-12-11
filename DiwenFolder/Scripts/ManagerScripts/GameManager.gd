extends Node

# Game Manager: The object that controls the game. 
# It is a global variable.

# The game over music controller 
var game_over_music: Control
# The turn manager 
var turn_manager: Node
# The turn log 
var turn_log: Node
# the inventory manager
var inventory_manager: Node
const STARTING_SP_POTION_AMOUNT: int = 10
var sp_potion_on_record: int = STARTING_SP_POTION_AMOUNT
# the party manager
var party_manager: Node

# The characters
# var players: Array[Node] = []
var enemy: Character
var player: Character

# Characters that have died (cleared or reset)
# var dead_characters: Array[Node]

# Prevents the game from starting more than once
var _start_queued: bool = false

# Game over event notifier
signal game_over(victor: String)

# Make important objects register themselves with the GameManager.
# Crucial to ensure everything load before the game starts. 
func register_player(p: Node):
	player = p
	_try_start()
func register_enemy(e: Node):
	enemy = e
	_try_start()
func register_turn_manager(t: Node):
	turn_manager = t
	_try_start()
func register_game_over_screen(s: Node):
	game_over_music = s
	_try_start()
func register_turn_log(l: Node):
	turn_log = l
	_try_start()
func register_inventory_manager(i: Node):
	inventory_manager = i
	_try_start()
func register_party_manager(p: Node):
	party_manager = p
	_try_start()
	
# Start game once every object is registered
# Every player is registered before the tunr queue is built
func _try_start():
	if _start_queued:
		return
	if turn_manager and turn_log and game_over_music and inventory_manager and party_manager and player and enemy:
		_start_queued = true
		call_deferred("_start_game")
		
func _start_game():
	turn_manager.initialize()
	
#Check whether a character has died
func is_dead(c: Character) -> bool:
	return c.is_dead

# Broadcast game_over event when the player or enemy is dead 
func register_dead(d: Node):
	if d == enemy:
		game_over.emit("Player")
	elif d == player:
		game_over.emit("Enemy")
		
# Reset the game
func reset_game():
	player.reset()
	#await get_tree().create_timer(1.0).timeout
	enemy.reset()
	#await get_tree().create_timer(1.0).timeout
	turn_manager.reset()
	#await get_tree().create_timer(1.0).timeout
	turn_log.reset()
	#await get_tree().create_timer(1.0).timeout
	inventory_manager.reset()
	#await get_tree().create_timer(1.0).timeout
	party_manager.reset()
	#await get_tree().create_timer(1.0).timeout
	
# Choices that carry over between fights
var chosen_attack: String = ""
var chosen_attack2: String = ""
var chosen_attack3: String = ""

# Clear everything tied to the current battle scene
func clear_battle_state():
	player = null
	enemy = null
	turn_manager = null
	game_over_music = null
	turn_log = null
	_start_queued = false
	inventory_manager = null
	party_manager = null

# Use this instead of calling change_scene_to_file directly
func go_to_scene(path: String):
	clear_battle_state()
	get_tree().change_scene_to_file(path)
	
	# The start screen scene. Change this if you save it somewhere else.
const START_SCREEN: String = "res://DiwenFolder/StartScreen.tscn"

# Begin a fresh run from the start screen
func start_new_game(first_scene: String):
	end_arcade()
	chosen_attack = ""
	chosen_attack2 = ""
	chosen_attack3 = ""
	reset_run_state()
	go_to_scene(first_scene)

# Leave the current fight and return to the start screen (restarts the game)
func go_to_start_screen():
	end_arcade()
	chosen_attack = ""
	chosen_attack2 = ""
	chosen_attack3 = ""
	reset_run_state()
	go_to_scene(ProjectSettings.get_setting("application/run/main_scene"))
	
func get_turn_number() -> int:
	return turn_manager.turn_number
	
# ---------- Arcade mode ----------
var arcade_mode: bool = false
var arcade_fights: Array[String] = []   # scene paths, in order
var arcade_index: int = 0
var arcade_from_story: bool = false

const ARCADE_START_SP_POTIONS: int = 20
const ARCADE_COMPLETE_SCENE: String = "res://ArcadeBossRush/ArcadeComplete.tscn"

# Upgrade Health for Arcade Mode
const CAT_BASE_MAX_HP: int = 500
const CAT_ARCADE_MAX_HP: int = 600
var cat_max_hp: int = CAT_BASE_MAX_HP

# Persists across fights in arcade mode
var arcade_sp_potions: int = ARCADE_START_SP_POTIONS

# Called by the Arcade loadout screen
func start_arcade(fight_scenes: Array[String], loadout: Array[String] = []):
	clear_battle_state()
	arcade_mode = true
	arcade_from_story = false
	arcade_fights = fight_scenes
	arcade_index = 0
	arcade_sp_potions = ARCADE_START_SP_POTIONS
	sp_potion_on_record = ARCADE_START_SP_POTIONS
	# From the loadout screen: use the three picked there.
	# From the story: keep the abilities already chosen.
	if loadout.size() >= 3:
		chosen_attack = loadout[0]    # hydro_cleanse / hydro_purify
		chosen_attack2 = loadout[1]   # earth_shield / earth_dust
		chosen_attack3 = loadout[2]   # canary_song / canary_nova
		cat_max_hp = CAT_ARCADE_MAX_HP
	go_to_scene(arcade_fights[0])

# Called when a fight is won in arcade mode
func arcade_fight_won():
	# Wait for 3 seconds 
	await get_tree().create_timer(3).timeout
	
	# Remember the potions left for the next fight
	if inventory_manager != null:
		sp_potion_on_record = inventory_manager.inventory["SP_potion"]
	
	arcade_index += 1
	if arcade_index >= arcade_fights.size():
		arcade_complete()

	else:
		go_to_scene(arcade_fights[arcade_index])

func arcade_complete():
	# Swap this for a congratulations scene later
	go_to_scene(ARCADE_COMPLETE_SCENE)

func end_arcade():
	arcade_mode = false
	arcade_fights = []
	arcade_index = 0
	arcade_from_story = false
	
# Wipes everything tied to the current run
func reset_run_state():
	end_arcade()
	cat_max_hp = CAT_BASE_MAX_HP
	chosen_attack = ""
	chosen_attack2 = ""
	chosen_attack3 = ""
	sp_potion_on_record = STARTING_SP_POTION_AMOUNT

func get_arcade_progress_text() -> String:
	return "Arcade: Fight %d / %d" % [arcade_index + 1, arcade_fights.size()]
