
# Feature 8: FAST TRAVEL SYSTEM
# Add to autoload/game.gd

var unlocked_fast_travel: Array = ["kamp1"]  # checkpoint IDs

func unlock_fast_travel(node_id: String) -> void:
	if not unlocked_fast_travel.has(node_id):
		unlocked_fast_travel.append(node_id)
		save()

func can_fast_travel_to(node_id: String) -> bool:
	return unlocked_fast_travel.has(node_id) and Game.is_cleared(node_id)

# In screens/map.gd, add fast travel button for unlocked checkpoints
# When entering a camp/checkpoint:
# Game.unlock_fast_travel(node_id)

# Fast travel UI in map screen
func _build_fast_travel() -> void:
	# Show list of unlocked fast travel points
	# Click to instantly travel (with confirmation)
