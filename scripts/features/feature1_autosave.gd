
# Feature 1: AUTO-SAVE SYSTEM
# Add to autoload/game.gd

func _on_node_changed(old_id: String, new_id: String) -> void:
	if new_id != "" and new_id != old_id:
		save()
		print("Auto-saved at node: ", new_id)

# In screens/map.gd _refresh_all() or after Game.current_node_id changes:
# Game._on_node_changed(previous_id, Game.current_node_id)
