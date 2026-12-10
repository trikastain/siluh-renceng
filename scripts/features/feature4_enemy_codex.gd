
# Feature 4: ENEMY CODEX / INSPECT SYSTEM
# Add to autoload/game.gd

var discovered_enemies: Dictionary = {}  # enemy_id -> {seen_count, max_hp_seen, moves_seen}

func discover_enemy(enemy_id: String, enemy_data: Dictionary) -> void:
	if not discovered_enemies.has(enemy_id):
		discovered_enemies[enemy_id] = {
			"seen_count": 0,
			"max_hp_seen": enemy_data.get("hp", 0),
			"moves_seen": [],
			"first_seen": Time.get_datetime_string()
		}
	discovered_enemies[enemy_id]["seen_count"] += 1
	# Update max HP if higher
	var current_hp := enemy_data.get("hp", 0)
	if current_hp > discovered_enemies[enemy_id]["max_hp_seen"]:
		discovered_enemies[enemy_id]["max_hp_seen"] = current_hp
	# Record moves
	for move in enemy_data.get("moves", []):
		if move not in discovered_enemies[enemy_id]["moves_seen"]:
			discovered_enemies[enemy_id]["moves_seen"].append(move)

func get_enemy_codex_entry(enemy_id: String) -> Dictionary:
	return discovered_enemies.get(enemy_id, {})

# In screens/battle.gd _setup_units() for each enemy:
# Game.discover_enemy(eid, ed)

# Add inspect button in battle UI that shows codex entry
