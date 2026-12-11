extends Character


# This is the script for the Baby Dragon boss of the game.
# Phase 1 (grounded): Fire Breath (2-turn charge, burns), Scale Armor, Dragon's Spirit.
# Phase 2 (flying): the same skills plus Aerial Strike (2-4 hits).

"""
Stats of the Baby Dragon
Base Attack = 200
Base Defense = 350
Base Health = 1000 (2nd Bar: 1500)
Play Character = false
SP = 0
Character Name = Baby Dragon
"""

# ---- Variation settings (defaults = story dragon) ----
# 0 = both phases (story), 1 = grounded only, 2 = flying only
@export_enum("Both phases", "Grounded only", "Flying only") var phase_mode: int = 0
@export var boss_name: String = "Baby Dragon"
@export var base_attack: float = 200.0
@export var phase_one_health: float = 1000.0   # grounded bar
@export var phase_two_health: float = 1500.0   # flying bar
@export var fire_breath_power: float = 250.0
@export var aerial_hit_power: float = 50.0

# Flying form: adjust in the Inspector (relative to the grounded sprite)
@export var flying_offset: Vector2 = Vector2.ZERO
@export var flying_scale: Vector2 = Vector2.ONE   # multiplier on the grounded scale

var grounded_position: Vector2
var grounded_scale: Vector2

const ARMOR_SHIELD_PERCENT: float = 0.12 # Shield gained per use (share of max HP)
const ARMOR_COOLDOWN: int = 3 # Usable once every 3 turns
const ARMOR_CHANCE: float = 0.5 # Chance to use it when off cooldown

const MEND_THRESHOLD: float = 0.5 # Only at or below 50% health
const MEND_HEAL_PERCENT: float = 0.15 # Healed per tick (share of max HP)
const MEND_TICKS: int = 3 # Number of heals

const AERIAL_MIN_HITS: int = 2
const AERIAL_MAX_HITS: int = 4
const AERIAL_CHANCE: float = 0.5 # Chance to pick it over Fire Breath (phase 2)

const PHASE_PAUSE: float = 2.0    # the bar stays empty, the dragon staggers
const REFILL_TIME: float = 1.5    # the new bar fills up
const PHASE_END_HOLD: float = 1.0

signal phase_change_finished
var changing_phase: bool = false
var phase_token: int = 0          # lets reset() cancel a transition in progress
var refill_tween: Tween

# Sprites: assign the flying texture in the Inspector
@export var flying_texture: Texture2D
@onready var sprite: Sprite2D = $DragonSprite

var grounded_texture: Texture2D
var original_modulate: Color

# Shield & Status UI 
@onready var shield_bar = get_node_or_null("DragonShieldBar")
@onready var shield_display = get_node_or_null("DragonShieldDisplay")
@onready var dragon_armor = get_node_or_null("DragonScaleArmor")
@onready var dragon_heal = get_node_or_null("DragonHeal")
@onready var dragon_charging = get_node_or_null("DragonCharging")
@onready var shield_cover = get_node_or_null("DragonShieldCover")
var shield_cover_modulate: Color

# Show or hide a UI node. Icons refresh their tooltip when they appear.
func _set_ui(node, on: bool):
	if node == null:
		return
	if on and node.has_method("update_tooltip"):
		node.update_tooltip()
	node.visible = on

# Sfx for attacks
@onready var sfx_fire_attack = get_node_or_null("sfx_fire_attack")
@onready var sfx_charge = get_node_or_null("sfx_charge")
@onready var sfx_air_strike = get_node_or_null("sfx_air_strike")
@onready var sfx_shield = get_node_or_null("sfx_shield")
@onready var sfx_heal1 = get_node_or_null("sfx_heal1")
@onready var sfx_phase = get_node_or_null("sfx_phase")
@onready var sfx_tick_damage = get_node_or_null("sfx_tick_damage")

# Shield stats
var shield: float
var max_shield: float

# Battle state
var phase: int = 1
var announce_phase_two: bool = false
var charging_fire: bool = false
var armor_cooldown: int = 0
var mend_used: bool = false
var mend_ticks_left: int = 0

# Set up
func _ready():
	# Assign stats and name to itself
	super.assign_stats(base_attack, 350, _start_health(), false)
	super.set_character_name(boss_name)
	health_changed.emit()
	
	# The shield bar is scaled to max health. No shield at the start.
	max_shield = max_health
	shield = 0
	shield_changed.emit()
	
	grounded_texture = sprite.texture
	grounded_position = sprite.position
	grounded_scale = sprite.scale
	phase = _start_phase()
	if phase_mode == 2:
		_use_flying_look()
	if shield_cover != null:
		shield_cover_modulate = shield_cover.modulate
	_show_shield_ui(false)
	_set_ui(dragon_heal, false)
	_set_ui(dragon_charging, false)
	
	# Dim itself until its turn
	sprite.modulate = Color(0.5, 0.5, 0.5)
	original_modulate = sprite.modulate
	
	# Register itself with GameManager
	GameManager.register_enemy(self)
	print("%s registered!" % boss_name)
	
func _use_flying_look():
	if flying_texture != null:
		sprite.texture = flying_texture
	sprite.position = grounded_position + flying_offset
	sprite.scale = grounded_scale * flying_scale

func _use_grounded_look():
	sprite.texture = grounded_texture
	sprite.position = grounded_position
	sprite.scale = grounded_scale

# Reset itself when called
func reset():
	super.assign_stats(attack, defense, _start_health(), is_play_character)
	max_shield = max_health
	_reset_skill_state()
	phase = _start_phase()
	announce_phase_two = false
	if phase_mode == 2:
		_use_flying_look()
	else:
		_use_grounded_look()
	health_changed.emit()
	shield_changed.emit()
	GameManager.turn_log.text = ""
	phase_token += 1
	changing_phase = false
	if refill_tween:
		refill_tween.kill()
	phase_change_finished.emit()
	if GameManager.player != null:
		GameManager.player.unlock_input()
	
# Clear shield, charge, cooldown and heal state (reset and phase change)
func _reset_skill_state():
	shield = 0
	_show_shield_ui(false)
	_set_ui(dragon_heal, false)
	_set_ui(dragon_charging, false)
	charging_fire = false
	armor_cooldown = 0
	mend_used = false
	mend_ticks_left = 0
	
	
# Play its turn
func play_turn():
	if changing_phase:
		await phase_change_finished
		
	# Undim when it is its turn
	sprite.modulate = Color(1, 1, 1)
	
	# Cooldown ticks down at the start of every turn
	armor_cooldown = maxi(0, armor_cooldown - 1)
	
	# What the log says before the dragon acts
	var intro := "%s eyes Catster..." % boss_name
	var intro_wait := 1.5
	if announce_phase_two:
		announce_phase_two = false
		intro_wait = 2.5
	elif mend_ticks_left > 0:
		mend_ticks_left -= 1
		super.heal(max_health * MEND_HEAL_PERCENT)
		intro = "Embers close %s's wounds..." % boss_name
		if mend_ticks_left == 0:
			_set_ui(dragon_heal, false)
	GameManager.turn_log.animate(intro, 1.0)
	await get_tree().create_timer(intro_wait).timeout
	
	# Do action
	await decide_action()
	
	# Give the player time to read what happened, then dim itself
	await get_tree().create_timer(2.5).timeout
	sprite.modulate = Color(0.5, 0.5, 0.5)
	
	# Enemy AI deciding what to do in its turn
func decide_action():
	# 1. Release the charged Fire Breath
	if charging_fire:
		fire_breath_release()
		return
	
	# 2. Ember Mend once per HP bar when at half health
	if health <= max_health * MEND_THRESHOLD and not mend_used:
		dragon_spirit()
		return
	
	# 3. Scale Armor when off cooldown (sometimes)
	if armor_cooldown == 0 and randf() < ARMOR_CHANCE:
		scale_armor()
		return
	
	# 4. Attack. Only in the flying phase can it use Aerial Strike.
	if phase == 2 and randf() < AERIAL_CHANCE:
		await aerial_strike()
	else:
		fire_breath_charge()
		
# Tooltip text for the status icons above the boss
func get_icon_tooltip(icon_name = "") -> String:
	match str(icon_name).to_lower():
		"dragon_scale_armor":
			return "Scale Armor: a shield that soaks up damage before health."
		"dragon_charging":
			return "Fire Breath: charging! Block next turn to halve the blast."
		"dragon_heal":
			return "Dragon's Spirit: heals over 2 turns."
		_:
			return "ERROR"

# List of Skills

# Fire Breath, turn 1: gather fire (no damage). Bturn 2: Unleash hell
func fire_breath_charge():
	charging_fire = true
	_set_ui(dragon_charging, true)
	print("The Dragon is charging its Fire Breath")
	_play_sfx(sfx_charge)
	GameManager.turn_log.animate("%s is inhaling..." % boss_name, 1.5)
	
# Fire Breath, turn 2: Unleash hell anad burns
func fire_breath_release():
	charging_fire = false
	_set_ui(dragon_charging, false)
	print("Dragon used Fire Breath")
	_play_sfx(sfx_fire_attack)
	GameManager.turn_log.animate("%s unleashed Fire Breath! Catster is burning!" % boss_name, 1.5)
	GameManager.player.got_dragon_fire_breath(self, fire_breath_power)
	

#The shield bar, label, cover and armor icon always appear and disappear togethe
func _show_shield_ui(on: bool):
	_set_ui(shield_bar, on)
	_set_ui(shield_display, on)
	_set_ui(shield_cover, on)
	_set_ui(dragon_armor, on)
	
# Flash the cover when the shield absorbs a hit
func shield_flash():
	if shield_cover == null:
		return
	for i in 2:
		shield_cover.modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.1).timeout
		shield_cover.modulate = shield_cover_modulate
		await get_tree().create_timer(0.1).timeout
	
# Scale Armor: adds a small shield every time
func scale_armor():
	shield = minf(shield + max_shield * ARMOR_SHIELD_PERCENT, max_shield)
	armor_cooldown = ARMOR_COOLDOWN
	shield_changed.emit()
	_show_shield_ui(true)
	_play_sfx(sfx_shield)
	print("Dragon used Scale Armor.")
	GameManager.turn_log.animate("%s hardened its scales!" % boss_name, 1.5)

# Dragon Spirit: heals now and again at the start of its next turn
func dragon_spirit():
	mend_used = true
	super.heal(max_health * MEND_HEAL_PERCENT)
	mend_ticks_left = MEND_TICKS - 1
	_set_ui(dragon_heal, true)
	print("Dragon used Dragon Spirit.")
	_play_sfx(sfx_heal1)
	GameManager.turn_log.animate("%s bathed in embers! Its wounds begin to close." % boss_name, 1.5)

# Aerial Strike (flying phase): 2-4 hits
func aerial_strike():
	var hits := randi_range(AERIAL_MIN_HITS, AERIAL_MAX_HITS)
	print("Dragon used Aerial Strike (%d hits)." % hits)
	GameManager.turn_log.animate("%s dives from the sky!" % boss_name, 1.0)
	for i in hits:
		await get_tree().create_timer(0.4).timeout
		_play_sfx(sfx_air_strike)
		GameManager.player.got_dragon_aerial_strike(self, aerial_hit_power)
		if GameManager.player.is_dead:
			break
	GameManager.player.flashed_once = false
	GameManager.turn_log.animate("%s struck Catster %d times!" % [boss_name, hits], 1.5)
	
# Phase change: the first time it "dies", it refills its HP bar and takes flight
func on_dead():
	print("on_dead called. phase = ", phase, ", health = ", health)
	if phase == 1 and phase_mode==0:
		phase = 2
		_enter_flying_phase()
		return
	super.on_dead()

func _enter_flying_phase():
	print("TRANSITION start")
	var token := phase_token
	changing_phase = true
	_lock_player(true)
	print("%s enters the flying phase!" % boss_name)
	_reset_skill_state()
	GameManager.turn_log.animate("%s staggers... but it isn't finished!" % boss_name, 1.5)
	
	# 1. The bar sits empty for a moment
	await get_tree().create_timer(PHASE_PAUSE).timeout
	if token != phase_token:
		return
	
	# 2. It changes form and the bar starts empty
	_play_sfx(sfx_phase)
	got_hit_effect()   # white flash
	_use_flying_look()
	GameManager.turn_log.animate("%s takes to the air" % boss_name, 1.5)
	max_health = phase_two_health
	max_shield = max_health
	health = 0.0
	health_changed.emit()
	shield_changed.emit()
	
	# 3. The new bar fills up
	refill_tween = create_tween()
	refill_tween.tween_method(_set_fill, 0.0, max_health, REFILL_TIME)
	await refill_tween.finished
	if token != phase_token:
		return
	
	# Let the player read before control returns
	await get_tree().create_timer(PHASE_END_HOLD).timeout
	if token != phase_token:
		return
	
	# 4. Make sure it ends exactly full, then give control back
	health = max_health
	health_changed.emit()
	changing_phase = false
	_lock_player(false)
	phase_change_finished.emit()
	
	print("TRANSITION done, health = ", health, " / ", max_health)

# Called by the tween every frame
func _set_fill(value: float):
	if not changing_phase:
		return
	health = value
	health_changed.emit()

func _lock_player(on: bool):
	var player = GameManager.player
	if player == null:
		return
	if on:
		player.lock_input()
	else:
		player.unlock_input()
	
# List of affected skills
func got_cat_pounce(attacker: Character, dmg_percentage: float):
	#_receive_hit((attacker.attack / self.defense) * dmg_percentage)
	if changing_phase: return
	# Different damage types to resolve shields
	var ability_damage = (attacker.attack / self.defense) * dmg_percentage
	var shield_damage = (attacker.attack / self.defense) * dmg_percentage * 1
	var combined_damage = ability_damage + shield_damage
	var health_damage = ability_damage
	
	# When there is a shield
	if shield > 0:
		# When shield is greater or equal to than the combined damage,
		# Subtract the combined damage from the shield 
		# Make health_damage 0
		if shield >= combined_damage:
			shield = shield - combined_damage
			health_damage = 0
			shield_flash()
		
		# When the shield is smaller than the combined damage (shield break)
		# Subtract the shield damage from the shield (clamped)
		# Subtract the remaining shield from the ability damage to get health damage
		else:
			shield = shield - shield_damage
			shield = clampf(shield, 0, shield)
			health_damage = ability_damage - shield
			shield = 0
			#shield_cover.hide()
		shield_changed.emit()
	if shield <= 0:
		_show_shield_ui(false)
	# Calculate health loss
	if health_damage > 0:
		print("Baby Dragon takes %f damage." % health_damage)
		super.take_damage(health_damage)
		print("After hit: health = ", health, ", phase = ", phase)
	got_hit_effect()
		
func got_cat_ult_scratch(attacker: Character, dmg_percentage: float):
	_receive_hit((attacker.attack / self.defense) * dmg_percentage)
	if mend_ticks_left > 0:
		mend_ticks_left = 0
		dragon_heal.hide()
		print("Dragon Spirit cancelled.")
		GameManager.turn_log.animate("Catster's Ultimate Scratch tore through the Dragon's healing!", 1.5)

func got_cat_earth_dust(attacker: Character, dmg_percentage: float):
	_receive_hit((attacker.attack / self.defense) * dmg_percentage)
func got_cat_earth_dust_tick(_attacker: Character, flat_damage: float):
	_take_flat_damage(flat_damage)

func _take_flat_damage(amount: float):
	if amount > 0:
		print("Dragon takes %f damage." % amount)
		super.take_damage(amount)
		got_hit_effect()
func got_cat_canary_nova(attacker: Character, dmg_percentage: float):
	_receive_hit((attacker.attack / self.defense) * dmg_percentage)
	
# ADD THE OTHER ABILITIES WHEN READY

# The shield absorbs damage first, the rest hits health
func _receive_hit(damage: float):
	if changing_phase: return
	if shield > 0:
		if shield >= damage:
			shield -= damage
			damage = 0.0
			shield_flash()
		else:
			damage -= shield
			shield = 0.0
		shield_changed.emit()
	if shield <= 0:
		_show_shield_ui(false)
	if damage > 0:
		print("Baby Dragon takes %f damage." % damage)
		super.take_damage(damage)
		print("After hit: health = ", health, ", phase = ", phase)
	got_hit_effect()

# Got hit special affect
func got_hit_effect():
	for i in 2:
		sprite.modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.1).timeout
		sprite.modulate = original_modulate
		await get_tree().create_timer(0.1).timeout

# Play a sound if that node exists
func _play_sfx(sfx):
	if sfx != null:
		sfx.play()
		
# Health bar the fight starts with
func _start_health() -> float:
	return phase_two_health if phase_mode == 2 else phase_one_health

# Phase the fight starts in
func _start_phase() -> int:
	return 2 if phase_mode == 2 else 1
	
	
