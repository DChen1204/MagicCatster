extends Character

# This is the script for the Canary Enemy 4 of the game.
# It has the air element magic and focuses on attacking. 
# Variation: 
# 1. Bubble almost do no damage,
# 2. lux arrow has more damage and more often 
# 3. Attack buff move is more often 

"""
Stats of the Canary
Base Attack = 400
Base Defense = 600
Base Health = 1700
Play Character = false
SP = 0
Character Name = Furbina
"""

# Constants
const BUBBLE_BOMB_DAMAGE_COUNTS: int = 3
const BUBBLE_BOMB_DAMAGE_LOW: float = 1
const BUBBLE_BOMB_DAMAGE_HIGH: float = 2

const LUX_ARROW_DAMAGE: float = 400
const LUX_ARROW_COOLDOWN: int = 3
var lux_arrow_countdown: int = 2
var lux_arrow_on_cooldown: bool = true

const SWAY_BEAT_ATTACK_INCREASE: float = 20
const SWAY_BEAT_COOLDOWN: int = 2
var sway_beat_countdown: int = 0
var sway_beat_on_cooldown: bool = false
var sway_beat_total_attack_increased: float = 0

const WHIRLWIND_COOLDOWN: int = 4
var whirlwind_countdown: int = 4
var whirlwind_on_cooldown: bool = true

"""
const DRAIN_HEALTH_COOLDOWN: int = 2
const DRAIN_HEALTH_DAMAGE: float = 0.1
const DRAIN_HEALTH_STOP_LIMIT: float = 0.1
var drain_health_countdown: int = 1
var drain_health_on_cooldown: bool = true
"""
# Sprite variables
@onready var sprite: Sprite2D = $CanarySprite
var original_modulate: Color

# Sfx for attacks
@onready var sfx_song = get_node_or_null("sfx_song")
@onready var sfx_nova1 = get_node_or_null("sfx_nova1")
@onready var sfx_nova2 = get_node_or_null("sfx_nova2")
@onready var sfx_tick_damage = get_node_or_null("sfx_tick_damage")
@onready var sfx_basicAttack2 = get_node_or_null("sfx_basicAttack2")

# Play a sound if that node exists
func _play_sfx(sfx):
	if sfx != null:
		sfx.play()
		

# UI elements
@onready var sway_beat_icon = get_node("CanarySwayBeatIcon")
@onready var lux_arrow_cover = get_node("CanaryArrowCover")
@onready var drain_health_icon = get_node("CanaryDrainHealthIcon")

# Set up
func _ready():
	# Assign stats and name to itself
	super.assign_stats(400, 600, 1700, false)
	super.set_character_name("Furbina")
	
	health_changed.emit()
	
	# Dim itself
	sprite.modulate = Color(0.5, 0.5, 0.5) 
	original_modulate = sprite.modulate
	
	# Hide icons and UI
	sway_beat_icon.update_tooltip()
	sway_beat_icon.hide()
	lux_arrow_cover.hide()
	drain_health_icon.update_tooltip()
	drain_health_icon.hide()
	
	# Register itself with GameManager
	GameManager.register_enemy(self)
	print("Furbina registered!")
	
	
# Reset itself when called
func reset():
	# reset basic stats 
	super.assign_stats(attack, defense, max_health, is_play_character)
	health_changed.emit()
	
	# reset other variables
	lux_arrow_countdown = 2
	lux_arrow_on_cooldown = true
	sway_beat_countdown = 0
	sway_beat_on_cooldown = false
	sway_beat_total_attack_increased = 0
	whirlwind_countdown = 4
	whirlwind_on_cooldown = true
	#drain_health_countdown = 1
	#drain_health_on_cooldown = true
	attack = 400
	
	# Hide icons
	sway_beat_icon.update_tooltip()
	sway_beat_icon.hide()
	lux_arrow_cover.hide()
	drain_health_icon.update_tooltip()
	drain_health_icon.hide()
	
# Play its turn
func play_turn():
	# Undim when it is its turn
	sprite.modulate = Color(1, 1, 1) 
	print("Canary play turn.")
	
	# Pause for some time to pretend thinking
	GameManager.turn_log.animate("Furbina is preparing to attack...", 1.0)
	await get_tree().create_timer(1.5).timeout
	decide_action()
	
	# Update Icon tooltip
	# sway_beat_icon.update_tooltip()
	
	# Dim itself after its turn
	await get_tree().create_timer(3.2).timeout
	sprite.modulate = Color(0.5, 0.5, 0.5)  
	
	
# Canary AI deciding what to do in its turn
func decide_action():
	
	# Self harm first
	#if drain_health_on_cooldown == false:
	#	canary_drain_health()
	
	# Shoot lux arrow if possble
	if lux_arrow_on_cooldown == false:
		canary_lux_arrow()
		
	# use whirlwin if possible (not the turn before lux arrow)
	elif whirlwind_on_cooldown == false:
		canary_whirlwind()
	
	# Sway beat if possible
	elif sway_beat_on_cooldown == false:
		canary_sway_beat()
	
	# Use Bubble bomb if possible
	else:
		#resolve_drain_health_countdown()
		resolve_sway_beat_countdown()
		resolve_whirlwind_countdown()
		if resolve_lux_arrow_countdown():
			canary_bubble_bomb()
	
# Basic attack
# Deal a few medium damages 
func canary_bubble_bomb():
	print("Canary used Bubble Bomb.")
	GameManager.turn_log.animate("Furbina used Bubble Bomb! Very weak air bombs exploded near Catster.", 1.5)
	for i in range(BUBBLE_BOMB_DAMAGE_COUNTS):
		await get_tree().create_timer(0.3).timeout
		var this_bubble_bomb_damage = randf_range(BUBBLE_BOMB_DAMAGE_LOW, BUBBLE_BOMB_DAMAGE_HIGH)
		GameManager.player.got_canary_bubble_bomb(self, this_bubble_bomb_damage)
		_play_sfx(sfx_basicAttack2)
	GameManager.player.flashed_once = false
	
# Ultimate attack
# Deal a very high damage
func canary_lux_arrow():
	print("Canary used Lux Arrow.")
	GameManager.turn_log.animate("Furbina shot the ultimate Sky-Shattering Lux Arrow!", 1.5)
	_play_sfx(sfx_nova1)
	_play_sfx(sfx_nova2)
	GameManager.player.got_canary_lux_arrow(self, LUX_ARROW_DAMAGE)
	lux_arrow_countdown = LUX_ARROW_COOLDOWN
	lux_arrow_on_cooldown = true
	lux_arrow_cover.hide()


# Attack Increase Move
func canary_sway_beat():
	print("Canary used Sway Beat.")
	_play_sfx(sfx_song)
	GameManager.turn_log.animate("Furbina used Sway to My Beat! Her attack is increased permanently.", 1.5)
	attack += SWAY_BEAT_ATTACK_INCREASE
	sway_beat_total_attack_increased += SWAY_BEAT_ATTACK_INCREASE
	sway_beat_countdown = SWAY_BEAT_COOLDOWN
	sway_beat_on_cooldown = true
	sway_beat_icon.show()
	sway_beat_icon.update_tooltip()
	
# Skip turn move
func canary_whirlwind():
	print("Canary used Whirl Wind.")
	_play_sfx(sfx_nova2)
	GameManager.turn_log.animate("Furbina flapped some whirlwind! Catster lost her balance.", 1.5)
	GameManager.player.got_canary_whirlwind(self)
	whirlwind_countdown = WHIRLWIND_COOLDOWN
	whirlwind_on_cooldown = true
	
	
# Self harm drain health move
"""
func canary_drain_health():
	if health > max_health * DRAIN_HEALTH_STOP_LIMIT:
		var damage = max_health * DRAIN_HEALTH_DAMAGE
		if health - damage <= max_health * DRAIN_HEALTH_STOP_LIMIT:
			drain_health_icon.hide()
		else:
			print("Canary used Drain Health.")
			super.take_damage(damage)
			_play_sfx(sfx_tick_damage)
			drain_health_countdown = DRAIN_HEALTH_COOLDOWN
			drain_health_on_cooldown = true
			drain_health_icon.show()
			drain_health_icon.update_tooltip()
	else:
		drain_health_icon.hide()
"""
	
# Resolve lux arrow countdown
# Return true if still in cooldown
func resolve_lux_arrow_countdown():
	lux_arrow_countdown -= 1
	if lux_arrow_countdown < 1:
		lux_arrow_on_cooldown = false
		GameManager.turn_log.animate("Furbina is preparing the ULTIMATE Sky-Shattering Lux Arrow...", 1.5)
		#whirlwind_allowed = false
		lux_arrow_cover.show()
		super.shake_rect(lux_arrow_cover, 99999)
		return false
	return true
	
# Resolve sway beat countdown
func resolve_sway_beat_countdown():
	sway_beat_countdown -= 1
	if sway_beat_countdown < 1:
		sway_beat_on_cooldown = false
	
# Resolve whirlwind countdown
func resolve_whirlwind_countdown():
	whirlwind_countdown -= 1
	if whirlwind_countdown < 1:
		whirlwind_on_cooldown = false
		
# Resolve drain health countdown
"""
func resolve_drain_health_countdown():
	drain_health_countdown -= 1
	if drain_health_countdown < 1:
		drain_health_on_cooldown = false
"""

# List of affected skills
func got_cat_pounce(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
func got_cat_ult_scratch(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
func got_cat_earth_dust(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
func got_cat_earth_dust_tick(attacker: Character, dmg_percentage: float):
	_receive_hit(attacker, dmg_percentage)
	
func _receive_hit(attacker: Character, dmg_percentage: float):
	var damage = (attacker.attack / self.defense) * dmg_percentage
	if damage > 0:
		print("Canary takes %f damage." % damage)
		super.take_damage(damage)
		got_hit_effect()
	
# Got hit special affect
func got_hit_effect():
	# Shakes
	super.shake_sprite(sprite)
	# Flashes
	for i in 2:
		sprite.modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.1).timeout
		sprite.modulate = original_modulate
		await get_tree().create_timer(0.1).timeout
		
func get_icon_tooltip(icon_name: String) -> String:
	match icon_name:
		"canary_sway_beat":
			return "Sway Beat: Attack increased by %d permanently." % [sway_beat_total_attack_increased]
		"canary_drain_health":
			return "Draining its own health for damage..."
	return "ICON TOOLTIP NOT FOUND"
