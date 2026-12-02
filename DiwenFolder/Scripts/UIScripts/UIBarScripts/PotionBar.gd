extends ProgressBar

# This script is to control Potion bars. 

#func _ready() -> void:
	# Sets the values of the potion bar
	#max_value = GameManager.inventory_manager.inventory["SP_potion"]
	#value = GameManager.inventory_manager.inventory["SP_potion"]
	
# Update the bar when potion count changes
func on_potion_count_changed() -> void:
	max_value = GameManager.STARTING_SP_POTION_AMOUNT
	value = GameManager.inventory_manager.inventory["SP_potion"]
