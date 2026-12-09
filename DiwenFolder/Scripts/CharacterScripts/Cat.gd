extends Character

# This is the script for the Cat Protagonist of the game.

"""
Initial stats of the Cat
Base Attack = 200
Base Defense = 200
Max Health = 500
Play Character = true
Max SP = 100
Character Name = Catster
"""

# Playtesting only: tick the abilities to unlock when a scene is run directly.
# Ignored in a normal playthrough (the popup choice is used) and in exported builds.
@export_flags("hydro_cleanse", "hydro_purify", "earth_shield", "earth_dust", "canary_song", "canary_nova") var debug_attacks: int = 0

# Skill tuning. Base Power is multiplied by POWER_SCALE to get
# the damage multiplier (50 -> 5.0)
# const POWER_SCALE: float = 0.1

const SP_RECOVER_RATE: int = 20

const BLOCK_COST: int = 10
const BLOCK_DAMAGE_MULT: float = 0.5

const POUNCE_COST: int = 30
const POUNCE_POWER: float = 250.0

const ULT_SCRATCH_COST: int = 60
const ULT_SCRATCH_POWER: float = 600
#600
const HYDRO_CLEANSE_COOLDOWN: int = 6
const HYDRO_CLEANSE_AMOUNT: float = 100
const HYDRO_CLEANSE_TURN: int = 4

const HYDRO_PURIFY_COOLDOWN: int = 3
const HYDRO_PURIFY_AMOUNT: float = 125

const EARTH_SHIELD_COOLDOWN: int = 5
const EARTH_SHIELD_PERCENTAGE: float = 0.25

const EARTH_DUST_DAMAGE: float = 300.0
const EARTH_DUST_TICK_DAMAGE: float = 100.0 
const EARTH_DUST_DURATION: int = 5
const EARTH_DUST_COOLDOWN: int = 7

const CANARY_SONG_ATTACK_MULT: float = 1.5   # Attack multiplier while the song lasts
const CANARY_SONG_DURATION: int = 3          
# Changed it to be the total cooldown
const CANARY_SONG_COOLDOWN: int = 6          # Turns after the boost ends before it can be used again

const CANARY_NOVA_POWER: float = 800     
#800  
const CANARY_NOVA_COOLDOWN: int = 5

#const SP_RECOVER_RATE: int = 30

# True while Block is active (until the start of the Cat's next turn)
var is_blocking: bool = false

# Emitted when the Cat finishes its one action, which ends its turn
signal action_finished

# True once the Cat has committed to an action this turn
var has_acted: bool = false

# The buttles for goldfish abilities
var hydro_cleanse_button: Button
var hydro_purify_button: Button
# Whether we have the following abilities unlocked
var hydro_cleanse: bool = false
var hydro_purify: bool = false
# Cooldown timers
var hydro_cleanse_on: bool = false
var hydro_cleanse_current_turn: int = 1
var hydro_purify_countdown: int = HYDRO_PURIFY_COOLDOWN
var hydro_cleanse_countdown: int = HYDRO_CLEANSE_COOLDOWN
var hydro_purify_on_cooldown: bool = false
var hydro_cleanse_on_cooldown: bool = false

# Turtle abilities
var earth_shield_button: Button
var earth_shield_unlocked: bool = false
var earth_shield_countdown: int = EARTH_SHIELD_COOLDOWN
var earth_shield_on_cooldown: bool = false

var earth_dust_button: Button
var earth_dust_unlocked: bool = false
var earth_dust_countdown: int = EARTH_DUST_COOLDOWN
var earth_dust_on_cooldown: bool = false
var earth_dust_on: bool = false
var earth_dust_current_turn: int = 1

# Canary abilites
var canary_song_button: Button
var canary_song_unlocked: bool = false
var canary_song_on: bool = false
var canary_song_turns_left: int = 0
var canary_song_countdown: int = CANARY_SONG_COOLDOWN
var canary_song_on_cooldown: bool = false

var canary_nova_button: Button
var canary_nova_unlocked: bool = false
var canary_nova_countdown: int = CANARY_NOVA_COOLDOWN
var canary_nova_on_cooldown: bool = false

# Canary attack variable
var skip_next_turn: bool = false

@onready var sprite: Sprite2D = $CatSprite
var original_modulate: Color
var flashed_once: bool = false

#SFX for attacks
@onready var sfx_ult_scratch = get_node_or_null("sfx_ult_scratch")
@onready var sfx_pounce = get_node_or_null("sfx_pounce")
@onready var sfx_block = get_node_or_null("sfx_block")
@onready var sfx_heal1 = get_node_or_null("sfx_heal1")
@onready var sfx_heal2 = get_node_or_null("sfx_heal2")
@onready var sfx_shield = get_node_or_null("sfx_shield")
@onready var sfx_tick_damage = get_node_or_null("sfx_tick_damage")
@onready var sfx_song = get_node_or_null("sfx_song")
@onready var sfx_nova1 = get_node_or_null("sfx_nova1")
@onready var sfx_nova2 = get_node_or_null("sfx_nova2")
@onready var sfx_burn = get_node_or_null("sfx_burn")
@onready var sfx_shield_break = get_node_or_null("sfx_shield_break")


# Status effect icons
@onready var cleanse_icon = get_node_or_null("CatCleanseIcon")
@onready var shield_bar = get_node_or_null("CatShieldBar")
@onready var shield_display = get_node_or_null("CatShieldDisplay")
@onready var shield_cover = get_node_or_null("CatShieldCover")
@onready var dust_icon = get_node_or_null("CatDustIcon")
@onready var sway_beat_icon = get_node_or_null("CatBuffIcon")
@onready var burn_icon = get_node_or_null("CatBurnIcon")

# Ability buttons
@onready var block_button = get_node("BlockButton")
@onready var pounce_button = get_node("PounceButton")
@onready var ult_button = get_node("UltButton")

# Shield stats 
var shield: float
var max_shield: float

# Set up
func _ready():
	# Assign stats and name to itself
	super.assign_stats(200, 200, 500, true, 100)
	base_attack = attack
	super.set_character_name("Catster") 
	
	# Notify SP change
	restore_sp(max_sp)
	
	# Notify health change
	health_changed.emit()
	
	# Shield
	max_shield = max_health
	shield = 0
	shield_changed.emit()
	
	# Add potential chosen attack
	add_chosen_attack()
	
	# Dim itself
	sprite.modulate = Color(0.5, 0.5, 0.5) 
	original_modulate = sprite.modulate
	
	# Get the chosen attack buttons
	detect_attack_buttons()
	
	# Hide icons
	if cleanse_icon != null:
		cleanse_icon.hide()
		cleanse_icon.update_tooltip()
	if dust_icon != null:
		dust_icon.hide()
		dust_icon.update_tooltip()
	if sway_beat_icon != null:
		sway_beat_icon.hide()
		sway_beat_icon.update_tooltip()
		
	# Register with GameManager
	GameManager.register_player(self)
	print("Catster registered!")

	
# Reset the character when resetting the game
func reset():
	# Reset basic stats
	super.assign_stats(attack, defense, max_health, is_play_character, max_sp)
	_set_blocking(false)
	restore_sp(max_sp)
	health_changed.emit()
	
	# reset shield
	shield = 0
	shield_changed.emit()
	
	# Hide icons
	if cleanse_icon != null:
		cleanse_icon.hide()
		cleanse_icon.update_tooltip()
	if dust_icon != null:
		dust_icon.hide()
		dust_icon.update_tooltip()
	if sway_beat_icon != null:
		sway_beat_icon.hide()
		sway_beat_icon.update_tooltip()
	if burn_icon != null:
		burn_icon.hide()
		burn_icon.update_tooltip()
	
	# Reset other stats
	
	# hydro cleanse reset 
	hydro_cleanse_on = false
	hydro_cleanse_current_turn = 1
	hydro_cleanse_countdown = HYDRO_CLEANSE_COOLDOWN
	hydro_cleanse_on_cooldown = false
	if hydro_cleanse_button:
		hydro_cleanse_button.disabled = false
	
	# hydro purify reset
	hydro_purify_countdown = HYDRO_PURIFY_COOLDOWN
	hydro_purify_on_cooldown = false
	if hydro_purify_button:
		hydro_purify_button.disabled = false
	
	# earth shield reset
	earth_shield_countdown = EARTH_SHIELD_COOLDOWN
	earth_shield_on_cooldown = false
	if earth_shield_button:
		earth_dust_button.disabled = false
	
	# earth dust reset
	earth_dust_on = false
	earth_dust_current_turn = 1
	earth_dust_countdown = EARTH_DUST_COOLDOWN
	earth_dust_on_cooldown = false
	if earth_dust_button:
		earth_dust_button.disabled = false
	
	# dragon burn reset
	is_burned = false
	burn_turns_left = 0
	
	# Other stuff 
	flashed_once = false
	is_blocking = false
	has_acted = false
	skip_next_turn = false
	
  # Canary Song reset
	canary_song_on = false
	canary_song_turns_left = 0
	canary_song_countdown = CANARY_SONG_COOLDOWN
	canary_song_on_cooldown = false

  # Canary Nova Reset
	canary_nova_countdown = CANARY_NOVA_COOLDOWN
	canary_nova_on_cooldown = false
	input_locked = false
	is_my_turn = false
	_refresh_attack()
	detect_attack_buttons()
	
	# reset attacks
	add_chosen_attack()
	detect_attack_buttons()
	disable_buttons(false)

# Called when it's its turn
func play_turn():
	# Undim when it is its turn
	sprite.modulate = Color(1, 1, 1,) 
	GameManager.party_manager.undim_party()
	
	if skip_next_turn:
		await get_tree().create_timer(1.0).timeout
		GameManager.turn_log.animate("Catster lost her balance! Her turn is skipped.", 1.0)
		await get_tree().create_timer(2.0).timeout
		skip_next_turn = false
	else:
		# Default text while the player picks an action
		await get_tree().create_timer(0.5).timeout
		# Burn hurts at the start of the turn
		if _resolve_burn():
			GameManager.turn_log.animate("The burn scorches Catster! (-%d HP)" % BURN_TICK_DAMAGE, 1.0)
			if is_dead:
				return  # the burn finished her off, the turn manager stops on its own
		else:
			GameManager.turn_log.animate("Catster prepares her next move.", 0.5)

		has_acted = false
		is_my_turn = true
		# Block from the last turn wears off
		_set_blocking(false)
		# Refills SP every turn 
		restore_sp(SP_RECOVER_RATE)
		
		# Enable buttons
		disable_buttons(false)
		
		# Resolve Goldfish Water Cleanse
		if hydro_cleanse_on:
			cat_resolve_hydro_cleanse()
			
		# Resolve Turtle Dust
		if earth_dust_on:
			cat_resolve_earth_dust()
			
		# resolve companion ability countdowns
		cat_resolve_countdowns()
		
		# Update icon tooltips
		if cleanse_icon != null:
			cleanse_icon.update_tooltip()
		if dust_icon != null:
			dust_icon.update_tooltip()
			
		# Update ability tooltips
		update_ability_tooltip()
				
		await action_finished
		is_my_turn = false
		
		# The burn's attack penalty ends after its last turn
		if is_burned and burn_turns_left == 0:
			is_burned = false
			_refresh_attack()
		
		# disable buttons
		disable_buttons(true)
	
	# Dim itself after its turn
	await get_tree().create_timer(1.0).timeout
	sprite.modulate = Color(0.5, 0.5, 0.5)
	GameManager.party_manager.dim_party()
	
	
# Skill Lists
# Block: Costs 10 SP, halves damage taken until the next playable turn
func cat_block():
	if not _begin_action(BLOCK_COST):
		return
	_set_blocking(true)
	print("Catster blocks.")
	GameManager.turn_log.animate("Catster is blocking...", 0.5)
	_play_sfx(sfx_block)
	await get_tree().create_timer(1.0).timeout
	_end_action()

# Pounce: Costs 30 SP, Base Power 100
func cat_pounce(target: Character):
	if not _begin_action(POUNCE_COST):
		return
	GameManager.turn_log.animate("Catster pounced onto the enemy.", 1.0)
	await get_tree().create_timer(1.2).timeout
	target.got_cat_pounce(self, POUNCE_POWER)
	print("Catster pounced onto enemy!")
	_play_sfx(sfx_pounce)
	await get_tree().create_timer(1.0).timeout
	_end_action()
		
# Ultimate Scratch: Costs 90 SP, Base Power 400
func cat_ult_scratch(target: Character):
	if not _begin_action(ULT_SCRATCH_COST):
		return
	GameManager.turn_log.animate("Catster unleashed her Ultimate Scratch!", 1.0)
	await get_tree().create_timer(1.2).timeout
	target.got_cat_ult_scratch(self, ULT_SCRATCH_POWER)
	print("Catster unleashed Ultimate Scratch!")
	_play_sfx(sfx_ult_scratch)
	await get_tree().create_timer(1.0).timeout
	_end_action()
	
# Hydro Cleanse: Heal hp over time
func cat_hydro_cleanse():
	if input_locked: return
	if hydro_cleanse_on_cooldown:
		return
	await get_tree().create_timer(0.5).timeout
	hydro_cleanse_on = true
	super.heal(HYDRO_CLEANSE_AMOUNT)
	GameManager.party_manager.shake_goldfish()
	hydro_cleanse_button.disabled = true
	hydro_cleanse_current_turn = 1
	hydro_cleanse_on_cooldown = true
	print("Cat used hydro cleanse.")
	GameManager.turn_log.animate("Catster called Poseidon for Hydro Cleanse.", 1.0)
	_play_sfx(sfx_heal2)
	await get_tree().create_timer(2.0).timeout
	cleanse_icon.show()
	cleanse_icon.update_tooltip()
	GameManager.party_manager.call_goldfish()
	#_end_action()
	
func cat_hydro_purify():
	if input_locked: return
	if hydro_purify_on_cooldown:
		return
	await get_tree().create_timer(0.5).timeout
	super.heal(HYDRO_PURIFY_AMOUNT)
	GameManager.party_manager.shake_goldfish()
	hydro_purify_button.disabled = true
	hydro_purify_on_cooldown = true
	print("Cat used hydro purify.")
	GameManager.turn_log.animate("Catster called Poseidon for Hydro Purify.", 1.0)
	_play_sfx(sfx_heal1)
	await get_tree().create_timer(2.0).timeout
	GameManager.party_manager.call_goldfish()
	#_end_action()
	
func cat_earth_shield():
	if input_locked: return
	if earth_shield_on_cooldown:
		return
	await get_tree().create_timer(0.5).timeout
	print("Cat used Earth Shield.")
	GameManager.turn_log.animate("Catster called Basalt for Earth Shield.", 1.0)
	shield += max_shield * EARTH_SHIELD_PERCENTAGE
	shield = clampf(shield, shield, max_shield)
	earth_shield_button.disabled = true
	GameManager.party_manager.shake_turtle()
	shield_changed.emit()
	shield_bar.show()
	shield_display.show()
	shield_cover.show()
	earth_shield_on_cooldown = true
	_play_sfx(sfx_shield)
	await get_tree().create_timer(2.0).timeout
	GameManager.party_manager.call_turtle()
	#_end_action()
	
func cat_earth_dust():
	if input_locked: return
	if earth_dust_on_cooldown:
		return
	await get_tree().create_timer(0.5).timeout
	print("Cat used Earth Dust.")
	GameManager.turn_log.animate("Catster called Basalt for Earth Dust.", 1.0)
	earth_dust_on = true
	earth_dust_current_turn = 0
	earth_dust_on_cooldown = true
	earth_dust_button.disabled = true
	GameManager.enemy.got_cat_earth_dust(self, EARTH_DUST_DAMAGE)
	GameManager.party_manager.shake_turtle()
	dust_icon.show()
	dust_icon.update_tooltip()
	_play_sfx(sfx_ult_scratch)
	await get_tree().create_timer(2.0).timeout
	GameManager.party_manager.call_turtle()
	#_end_action()
	
func cat_canary_song():
	if input_locked: return
	if canary_song_on or canary_song_on_cooldown:
		return
	await get_tree().create_timer(0.5).timeout
	print("Cat used Canary Song.")
	GameManager.turn_log.animate("Catster asked Turbina to sing! Her attacks grow stronger.", 1.0)
	_play_sfx(sfx_song)
	canary_song_on = true
	canary_song_turns_left = CANARY_SONG_DURATION
	canary_song_on_cooldown = true
	canary_song_countdown = CANARY_SONG_COOLDOWN
	canary_song_button.disabled = true
	GameManager.party_manager.shake_canary()
	_refresh_attack()
	await get_tree().create_timer(2.0).timeout
	GameManager.party_manager.call_canary()
	sway_beat_icon.show()
	sway_beat_icon.update_tooltip()


func cat_canary_nova():
	if input_locked: return
	if canary_nova_on_cooldown:
		return
	canary_nova_on_cooldown = true
	canary_nova_button.disabled = true
	GameManager.turn_log.animate("Catster called Turbina for Whirlwind Nova!", 1.0)
	_play_sfx(sfx_nova1)
	_play_sfx(sfx_nova2)
	GameManager.party_manager.shake_canary()
	await get_tree().create_timer(1.2).timeout
	GameManager.enemy.got_cat_canary_nova(self, CANARY_NOVA_POWER)
	_play_sfx(sfx_ult_scratch)
	print("Cat used Canary Nova.")
	await get_tree().create_timer(1.0).timeout
	GameManager.party_manager.call_canary()
	
	
# Hover text for the skill buttons
func get_skill_tooltip(skill_name: String) -> String:
	match skill_name:
		"block":
			return "Cost: %d SP\nHalves the damage you take until your next turn.\nEnds Turn" % BLOCK_COST
		"pounce":
			return "Cost: %d SP\nPower: %d\nA quick strike that does damage. Do double damage to shields.\nEnds Turn"% [POUNCE_COST, POUNCE_POWER]
		"ult":
			return "Cost: %d SP\nPower: %d\nA devastating scratch with big damage.\nCan also cancel multi-turn healing.\nEnds Turn" % [ULT_SCRATCH_COST, ULT_SCRATCH_POWER]
		"cleanse":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nCall Poseidon to heal %d HP over %d turns." % [HYDRO_CLEANSE_COOLDOWN, hydro_cleanse_countdown, HYDRO_CLEANSE_AMOUNT, HYDRO_CLEANSE_TURN]
		"purify":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nCall Poseidon to heal %d HP." % [HYDRO_PURIFY_COOLDOWN, hydro_purify_countdown, HYDRO_PURIFY_AMOUNT]
		"shield":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nCall Basalt to create a %d HP Shield." % [EARTH_SHIELD_COOLDOWN, earth_shield_countdown, EARTH_SHIELD_PERCENTAGE * max_shield]
		"dust":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nCall Basalt to deal %d power damage per turn for %d turns." % [EARTH_DUST_COOLDOWN, earth_dust_countdown, EARTH_DUST_TICK_DAMAGE, EARTH_DUST_DURATION]
		"song":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nCall Turbina to sing: +%d%% attack for %d turns." % [CANARY_SONG_COOLDOWN, canary_song_countdown, (CANARY_SONG_ATTACK_MULT - 1.0) * 100, CANARY_SONG_DURATION]
		"nova":
			return "Cooldown: %d turns.\nRemaining Cooldown: %d turns.\nPower: %d\nCall Turbina for a huge strike." % [CANARY_NOVA_COOLDOWN, canary_nova_countdown, CANARY_NOVA_POWER]
	return ""
	
func update_ability_tooltip():
	if hydro_cleanse:
		hydro_cleanse_button.update_tooltip()
	if hydro_purify:
		hydro_purify_button.update_tooltip()
	if earth_shield_unlocked:
		earth_shield_button.update_tooltip()
	if earth_dust_unlocked:
		earth_dust_button.update_tooltip()
	if canary_song_unlocked:
		canary_song_button.update_tooltip()
	if canary_nova_unlocked:
		canary_nova_button.update_tooltip()
	
# Tooltips for icons
func get_icon_tooltip(skill_name: String) -> String:
	match skill_name:
		"cat_cleanse":
			return "Hydro Cleanse: Heal %d per turn for another %d turn(s)." % [HYDRO_CLEANSE_AMOUNT, HYDRO_CLEANSE_TURN - hydro_cleanse_current_turn]
		"cat_dust":
			return "Earth Dust: Take %d power damage per turn for another %d turn(s)." % [EARTH_DUST_TICK_DAMAGE, EARTH_DUST_DURATION - earth_dust_current_turn]
		"canary_sway_beat":
			return "Canary Song: Attack is boosted by 50%"
		"cat_burn":
			return "Take 20 dmg each turn and \ncut attacking power by 25% for 3 turns"
	return "TOOLTIP NOT FOUND"
	
# Starts an action. Allowed once per turn, and only with enough SP.
# Return false (and changes nothing) if it can't be taken, so a failed
# click doesn't use up the turn
func _begin_action(cost: int) -> bool:
	if input_locked or has_acted or sp < cost:
		return false
	if has_acted or sp < cost:
		return false
	has_acted = true
	sp -= cost
	sp_changed.emit()
	return true

# Finish the action, which ends the Catster's turn
func _end_action():
	action_finished.emit()

# Got affected by skills list

# Goldfish list
func got_goldfish_bubble_attack(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	got_hit_effect()
	
func cat_resolve_hydro_cleanse():
	hydro_cleanse_current_turn += 1
	if hydro_cleanse_current_turn >= HYDRO_CLEANSE_TURN:
		hydro_cleanse_on = false
		cleanse_icon.hide()
	print("Cat continue cleanse.")
	super.heal(HYDRO_CLEANSE_AMOUNT)
	
# resolve the companion skill cooldowns 
func cat_resolve_countdowns():
	if hydro_cleanse and hydro_cleanse_on_cooldown:
		hydro_cleanse_countdown -= 1
		if hydro_cleanse_countdown < 1:
			hydro_cleanse_on_cooldown = false
			hydro_cleanse_countdown = HYDRO_CLEANSE_COOLDOWN
			hydro_cleanse_button.disabled = false
			cleanse_icon.hide()
			GameManager.party_manager.call_goldfish()
	
	if hydro_purify and hydro_purify_on_cooldown:
		hydro_purify_countdown -= 1
		if hydro_purify_countdown < 1:
			hydro_purify_on_cooldown = false
			hydro_purify_countdown = HYDRO_PURIFY_COOLDOWN
			hydro_purify_button.disabled = false
			GameManager.party_manager.call_goldfish()
			
	if earth_shield_unlocked and earth_shield_on_cooldown:
		earth_shield_countdown -= 1
		if earth_shield_countdown < 1:
			earth_shield_on_cooldown = false
			earth_shield_countdown = EARTH_SHIELD_COOLDOWN
			earth_shield_button.disabled = false
			GameManager.party_manager.call_turtle()
			
	if earth_dust_unlocked and earth_dust_on_cooldown:
		earth_dust_countdown -= 1
		if earth_dust_countdown < 1:
			earth_dust_on_cooldown = false
			earth_dust_countdown = EARTH_DUST_COOLDOWN
			earth_dust_button.disabled = false
			GameManager.party_manager.call_turtle()
	
	# Song: runs out first, then the cooldown counts down
	if canary_song_on:
		canary_song_turns_left -= 1
		if canary_song_turns_left < 1:
			canary_song_on = false
			sway_beat_icon.hide()
			_refresh_attack()
	
	if canary_song_unlocked and canary_song_on_cooldown:
		canary_song_countdown -= 1
		if canary_song_countdown < 1:
			canary_song_on_cooldown = false
			canary_song_countdown = CANARY_SONG_COOLDOWN
			canary_song_button.disabled = false
			GameManager.party_manager.call_canary()
	
	if canary_nova_unlocked and canary_nova_on_cooldown:
		canary_nova_countdown -= 1
		if canary_nova_countdown < 1:
			canary_nova_on_cooldown = false
			canary_nova_countdown = CANARY_NOVA_COOLDOWN
			canary_nova_button.disabled = false
			GameManager.party_manager.call_canary()		

# Turtle list
func got_turtle_bite_dust(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	got_hit_effect()
func got_turtle_tick_damage(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	got_hit_effect()
	_play_sfx(sfx_tick_damage)
func got_turtle_emerald_splash(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	if !flashed_once:
		got_hit_effect()
		flashed_once = true
func got_turtle_reflect_damage(attacker: Character, dmg: float):
	if health > 2:
		if dmg > health - 2:
			take_damage(health - 2)
		take_damage(dmg)
		got_hit_effect()
		
func cat_resolve_earth_dust():
	earth_dust_current_turn += 1
	if earth_dust_current_turn >= EARTH_DUST_DURATION:
		earth_dust_on = false
		dust_icon.hide()
	print("Cat continue Dust.")
	GameManager.enemy.got_cat_earth_dust_tick(self, EARTH_DUST_TICK_DAMAGE)
	_play_sfx(sfx_tick_damage)
		
# Canary list
func got_canary_bubble_bomb(attacker: Character, dmg_percentage: float):
	_play_sfx(sfx_ult_scratch)
	_receive_hit(attacker, dmg_percentage)
	if !flashed_once:
		got_hit_effect()
		flashed_once = true
func got_canary_lux_arrow(attacker: Character, dmg_percentage: float):
	_play_sfx(sfx_ult_scratch)
	_receive_hit(attacker, dmg_percentage)
	got_hit_effect()
func got_canary_whirlwind(attacker: Character):
	skip_next_turn = true
	

# Show or hide the Cat's shield bar, label and cover together
func _show_shield_ui(on: bool):
	for node in [shield_bar, shield_display, shield_cover]:
		if node != null:
			node.visible = on

# Shared damage handling for every enemy attack
func _receive_hit(attacker: Character, dmg_percentage: float):
	var damage = (attacker.attack / self.defense) * dmg_percentage
	if is_blocking:
		damage *= BLOCK_DAMAGE_MULT
	var health_damage = damage
	
	# When there is a shield
	if shield > 0:
		# When shield is greater or equal to than the ability damage,
		# Subtract the ability damage from the shield 
		# Make health_damage 0
		if shield >= damage:
			shield = shield - damage
			health_damage = 0
		
		# When the shield is smaller than the ability damage (shield break)
		# Subtract the remaining shield from the ability damage to get health damage
		else:
			health_damage = damage - shield
			_play_sfx(sfx_shield_break)
			shield = 0
		shield_changed.emit()
		if shield <= 0:
			_show_shield_ui(false)

	if health_damage:
		print("Cat takes %f damages." % health_damage)
		take_damage(health_damage)
		
		
# Dragon List

# Set by the Baby Dragon while it changes phase, so nothing can be used meanwhile
var input_locked: bool = false
# True from the moment her turn opens until her action finishes
var is_my_turn: bool = false

func lock_input():
	input_locked = true
	disable_buttons(true)

func unlock_input():
	input_locked = false
	if is_my_turn and not has_acted:
		disable_buttons(false)

# Burn (from the Baby Dragon's Fire Breath)
const BURN_DURATION: int = 3			# Number of the Cat's turns it lasts
const BURN_TICK_DAMAGE: float = 20.0	# Chip damage at the start of each turn
const BURN_ATTACK_MULT: float = 0.75	# Attack multiplier while burned (Pokemon uses 0.5)
var burn_turns_left: int = 0
var is_burned: bool = false
var base_attack: float

func got_dragon_fire_breath(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	got_hit_effect()
	if not is_dead:
		_apply_burn()

func got_dragon_aerial_strike(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	if !flashed_once:
		got_hit_effect()
		flashed_once = true

# Burn: chip damage each turn, and weaker attacks while it lasts
func _apply_burn():
	# Already burning: don't refresh the timer or replay the effect
	if is_burned and burn_turns_left > 0:
		return
	burn_turns_left = BURN_DURATION
	is_burned = true
	burn_icon.show()
	_play_sfx(sfx_burn)
	
	_refresh_attack()
	
# Attack = base, minus burn, plus song boost
func _refresh_attack():
	attack = base_attack
	if is_burned:
		attack *= BURN_ATTACK_MULT
	if canary_song_on:
		attack *= CANARY_SONG_ATTACK_MULT
	if canary_song_on && is_burned:
		attack *= 1.25

# Returns true if the burn hurt her this turn
func _resolve_burn() -> bool:
	if burn_icon == null:
		return false
	if burn_turns_left <= 0:
		burn_icon.hide()
		return false
	burn_turns_left -= 1
	print("Cat takes %f burn damage." % BURN_TICK_DAMAGE)
	_play_sfx(sfx_burn)
	take_damage(BURN_TICK_DAMAGE)
	return true


# Turn Block on or off, and tint the sprite so the player can see it
func _set_blocking(on: bool):
	is_blocking = on
	var sprite = get_node_or_null("CatSprite")
	if sprite:
		sprite.modulate = Color(0.6, 0.8, 1.0) if on else Color(1, 1, 1)

# Play a sound if that node exists
func _play_sfx(sfx):
	if sfx != null:
		sfx.play()
		
# Flash effect for getting hit
func got_hit_effect():
	# Shake
	super.shake_sprite(sprite)
	
	# Flash
	for i in 2:
		sprite.modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.1).timeout
		sprite.modulate = original_modulate
		await get_tree().create_timer(0.1).timeout
		
		
# Restore SP function
func restore_sp(amount: int):
	sp += amount;
	sp = clamp(sp, 0, max_sp)
	sp_changed.emit()
	disable_buttons(false)
	
	
# Read and add chosen attack(s)
func add_chosen_attack():
	# A real playthrough: the popup picked exactly one
	# hydro_cleanse / hydro_purify
	if !GameManager.chosen_attack.is_empty():
		_unlock_attack(GameManager.chosen_attack)
	elif OS.is_debug_build():
		if debug_attacks & 1:
			_unlock_attack("hydro_cleanse")
		if debug_attacks & 2:
			_unlock_attack("hydro_purify")
	
	# earth_shield / earth_dust
	if !GameManager.chosen_attack2.is_empty():
		_unlock_attack(GameManager.chosen_attack2)
	elif OS.is_debug_build():
		if debug_attacks & 4:
			_unlock_attack("earth_shield")
		if debug_attacks & 8:
			_unlock_attack("earth_dust")
			
	# canary_song / canary_nova
	if !GameManager.chosen_attack3.is_empty():
		_unlock_attack(GameManager.chosen_attack3)
	elif OS.is_debug_build():
		if debug_attacks & 16:
			_unlock_attack("canary_song")
		if debug_attacks & 32:
			_unlock_attack("canary_nova")

	
func _unlock_attack(attack_name: String):
	print("Adding attack %s." % attack_name)
	match attack_name:
		"hydro_cleanse":
			hydro_cleanse = true
		"hydro_purify":
			hydro_purify = true
		"earth_shield":
			earth_shield_unlocked = true
		"earth_dust":
			earth_dust_unlocked = true
		"canary_song":
			canary_song_unlocked = true
		"canary_nova":
			canary_nova_unlocked = true
		
	var attack_to_add_1 = GameManager.chosen_attack
	var attack_to_add_2 = GameManager.chosen_attack2
	if !attack_to_add_1.is_empty():
		print("Adding attack %s." % attack_to_add_1)
		if attack_to_add_1 == "hydro_cleanse":
			hydro_cleanse = true
		elif attack_to_add_1 == "hydro_purify":
			hydro_purify = true
	if !attack_to_add_2.is_empty():
		print("Adding attack %s." % attack_to_add_2)
		if attack_to_add_2 == "earth_shield":
			earth_shield_unlocked = true
		elif attack_to_add_2 == "earth_dust":
			earth_dust_unlocked = true

# Display ability texts
func detect_attack_buttons():
	hydro_cleanse_button = get_node_or_null("CleanseButton")
	if hydro_cleanse_button != null:
		if hydro_cleanse:
			hydro_cleanse_button.show()
		else:
			hydro_cleanse_button.hide()
		
	hydro_purify_button = get_node_or_null("PurifyButton")
	if hydro_cleanse_button != null:
		if hydro_purify:
			hydro_purify_button.show()
		else:
			hydro_purify_button.hide()
			
	earth_shield_button = get_node_or_null("ShieldButton")
	if earth_shield_button != null:
		if earth_shield_unlocked:
			earth_shield_button.show()
		else:
			earth_shield_button.hide()
		shield_bar.hide()
		shield_display.hide()
		shield_cover.hide()
		#earth_shield_button.update_tooltip()
		
	earth_dust_button = get_node_or_null("DustButton")
	if earth_dust_button != null:
		if earth_dust_unlocked:
			earth_dust_button.show()
		else:
			earth_dust_button.hide()		
		#earth_dust_button.update_tooltip()
	
	canary_song_button = get_node_or_null("SongButton")
	if canary_song_button != null:
		canary_song_button.visible = canary_song_unlocked
	
	canary_nova_button = get_node_or_null("NovaButton")
	if canary_nova_button != null:
		canary_nova_button.visible = canary_nova_unlocked		

# Disable buttons, for turn transition and sp cost
func disable_buttons(disable_button: bool):
	if input_locked:
		disable_button = true
	if disable_button == false:
		if sp >= BLOCK_COST:
			block_button.disabled = false
		if sp >= POUNCE_COST:
			pounce_button.disabled = false
		if sp >= ULT_SCRATCH_COST:
			ult_button.disabled = false
	else:
		block_button.disabled = true
		pounce_button.disabled = true
		ult_button.disabled = true
	
	if hydro_cleanse_button != null:
		if hydro_cleanse_on_cooldown == false:
			hydro_cleanse_button.disabled = disable_button
	
	if hydro_purify_button != null:
		if hydro_purify_on_cooldown == false:
			hydro_purify_button.disabled = disable_button
	
	if earth_shield_button != null:
		if earth_shield_on_cooldown == false:
			earth_shield_button.disabled = disable_button
			
	if earth_dust_button != null:
		if earth_dust_on_cooldown == false:
			earth_dust_button.disabled = disable_button
	
	if canary_song_button != null:
		if not canary_song_on and not canary_song_on_cooldown:
			canary_song_button.disabled = disable_button
	
	if canary_nova_button != null:
		if not canary_nova_on_cooldown:
			canary_nova_button.disabled = disable_button		
			
