
# Feature 2: BATTLE LOG HISTORY
# Add to autoload/game.gd

var battle_log_history: Array = []
const MAX_LOG_HISTORY := 100

func add_to_battle_log(entry: String) -> void:
	var timestamp = Time.get_datetime_string()
	battle_log_history.append("[%s] %s" % [timestamp, entry])
	if battle_log_history.size() > MAX_LOG_HISTORY:
		battle_log_history.pop_front()

func get_battle_log(count: int = 20) -> Array:
	var start = max(0, battle_log_history.size() - count)
	return battle_log_history.slice(start, battle_log_history.size())

# In screens/battle.gd _log() function, also call:
# Game.add_to_battle_log(text)
