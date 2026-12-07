extends Control

# The fights, in order. Drag the scenes in here in the Inspector.
@export var fights: Array[PackedScene] = []
# Testing only: start from this fight (0 = the first one)
@export var debug_start_index: int = 0

@onready var choices: Array[OptionButton] = [%FishChoice, %TurtleChoice, %BirdChoice]
@onready var summary: Label = %Summary
@onready var start_button: Button = %StartButton
@onready var back_button: Button = %BackButton

# One list per boss. "id" must match what Cat.gd's _unlock_attack() expects.
# Keep the descriptions in sync with the Cat's constants.
const ABILITIES = [
	[
		{"id": "hydro_cleanse", "name": "Hydro Cleanse", "desc": "Heal 50 HP now and 50 per turn for 5 turns. Cooldown 5 turns."},
		{"id": "hydro_purify", "name": "Hydro Purify", "desc": "Heal 125 HP at once. Cooldown 3 turns."},
	],
	[
		{"id": "earth_shield", "name": "Earth Shield", "desc": "Gain a shield worth 40% your max HP. Cooldown 5 turns."},
		{"id": "earth_dust", "name": "Earth Dust", "desc": "300 damage now and 100 hp per turn for 5 turns. Cooldown 5 turns."},
	],
	[
		{"id": "canary_song", "name": "Canary Song", "desc": "+50% attack for 3 turns. Usable again 3 turns after it ends."},
		{"id": "canary_nova", "name": "Whirlwind Nova", "desc": "A huge 800-power strike. Cooldown 5 turns."},
	],
]

# Turn the PackedScene slots into paths. Returns [] if any slot is empty.
func _scene_paths() -> Array[String]:
	var scenes: Array[String] = []
	for fight in fights:
		if fight == null:
			push_error("ArcadeMode: one of the Fights slots is empty.")
			return []
		scenes.append(fight.resource_path)
	return scenes

func _ready() -> void:
	# Coming from the story: skip this screen and keep the story abilities
	if GameManager.arcade_from_story:
		var story_scenes := _scene_paths()
		if not story_scenes.is_empty():
			GameManager.start_arcade(story_scenes)   # no loadout = keep story abilities
			return
		GameManager.arcade_from_story = false   # slots are broken, fall through to the normal screen
		
	# Fill each dropdown
	for i in choices.size():
		var option: OptionButton = choices[i]
		option.clear()
		for ability in ABILITIES[i]:
			option.add_item(ability["name"])
			var index := option.item_count - 1
			option.set_item_metadata(index, ability["id"])
			option.set_item_tooltip(index, ability["desc"])
		option.select(0)
		option.item_selected.connect(_on_choice_changed)
	
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	if fights.is_empty():
		start_button.disabled = true
		summary.text = "No fights assigned! Fill the Fights array on this node in the Inspector."
	else:
		_refresh_summary()
	
	start_button.grab_focus()


func _on_choice_changed(_index: int) -> void:
	UiAudio.play_click()
	_refresh_summary()

# Show what the three current picks do
func _refresh_summary() -> void:
	var lines: Array[String] = []
	for i in choices.size():
		var picked: Dictionary = ABILITIES[i][choices[i].selected]
		lines.append("%s: %s" % [picked["name"], picked["desc"]])
	summary.text = "\n".join(lines)

func _on_start_pressed() -> void:
	UiAudio.play_click()
	
	var scenes := _scene_paths()
	if scenes.is_empty():
		summary.text = "One of the Fights slots is empty."
		return
	
	var loadout: Array[String] = []
	for option in choices:
		loadout.append(option.get_item_metadata(option.selected))
	
	GameManager.start_arcade(scenes, loadout)


func _on_back_pressed() -> void:
	UiAudio.play_click()
	GameManager.go_to_start_screen()
