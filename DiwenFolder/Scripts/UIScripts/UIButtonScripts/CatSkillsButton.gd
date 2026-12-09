extends Button

# This script is to control Cat Skills. Pick which skill in the Inspector.

enum Skill { BLOCK, POUNCE, ULT, CLEANSE, PURIFY, SHIELD, DUST, SONG, NOVA }

@export var skill: Skill = Skill.POUNCE
@export var attacker: Character
@export var target: Character

@onready var bar: ProgressBar = get_node_or_null("ProgressBar")

func _ready() -> void:
	pressed.connect(_on_pressed)
	# Hover text comes from Cat.gd, so costs always match its constants
	if is_instance_valid(attacker):
		tooltip_text = attacker.get_skill_tooltip(Skill.keys()[skill].to_lower())
		
func update_tooltip() -> void:
	if is_instance_valid(attacker):
		tooltip_text = attacker.get_skill_tooltip(Skill.keys()[skill].to_lower())
	if bar != null:
		match skill:
			Skill.CLEANSE:
				bar.max_value = attacker.HYDRO_CLEANSE_COOLDOWN
				bar.value = attacker.HYDRO_CLEANSE_COOLDOWN - attacker.hydro_cleanse_countdown
			Skill.PURIFY:
				bar.max_value = attacker.HYDRO_PURIFY_COOLDOWN
				bar.value = attacker.HYDRO_PURIFY_COOLDOWN - attacker.hydro_purify_countdown
			Skill.SHIELD:
				bar.max_value = attacker.EARTH_SHIELD_COOLDOWN
				bar.value = attacker.EARTH_SHIELD_COOLDOWN - attacker.earth_shield_countdown
			Skill.DUST:
				bar.max_value = attacker.EARTH_DUST_COOLDOWN
				bar.value = attacker.EARTH_DUST_COOLDOWN - attacker.earth_dust_countdown
			Skill.SONG:
				bar.max_value = attacker.CANARY_SONG_COOLDOWN
				bar.value = attacker.CANARY_SONG_COOLDOWN - attacker.canary_song_countdown
			Skill.NOVA:
				bar.max_value = attacker.CANARY_NOVA_COOLDOWN
				bar.value = attacker.CANARY_NOVA_COOLDOWN - attacker.canary_nova_countdown




func _on_pressed() -> void:
	UiAudio.play_click()
	if not (is_instance_valid(attacker) and is_instance_valid(target)):
		return
	# Only act during the attacker's own turn
	if not GameManager.turn_manager.get_active_character(attacker):
		return
	match skill:
		Skill.BLOCK:
			attacker.cat_block()
		Skill.POUNCE:
			attacker.cat_pounce(target)
		Skill.ULT:
			attacker.cat_ult_scratch(target)
		Skill.CLEANSE:
			attacker.cat_hydro_cleanse()
		Skill.PURIFY:
			attacker.cat_hydro_purify()
		Skill.SHIELD:
			attacker.cat_earth_shield()
		Skill.DUST:
			attacker.cat_earth_dust()
		Skill.SONG:
			attacker.cat_canary_song()
		Skill.NOVA:
			attacker.cat_canary_nova()
