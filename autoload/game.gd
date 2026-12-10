extends Node

## Global game state, progression, saving and loading.

const SAVE_PATH := "user://siluh_save.json"

var player: Dictionary = {}
var cleared: Array[String] = []
var flags: Dictionary = {}
var current_node_id: String = "prologu"
var last_checkpoint: String = "kamp1"
var visited: Array[String] = []
var is_new_game_plus: bool = false
var legacy_data: Dictionary = {}  # carried from previous completion

# Feature 1: Auto-save
var previous_node_id: String = ""

# Feature 2: Battle Log History
var battle_log_history: Array = []
const MAX_LOG_HISTORY := 100

# Feature 10: Settings & Accessibility
var settings := {
	"text_speed": 1.0,
	"auto_battle": false,
	"show_damage_numbers": true,
	"screen_shake": true,
	"high_contrast": false,
	"font_size": 1.0,
	"colorblind_mode": "none",
	"language": "id",
	"music_volume": 0.8,
	"sfx_volume": 0.8,
	"auto_save": true,
	"battle_animations": true,
	"difficulty": "normal",
}

# Feature 5: Difficulty Scaling
const DIFFICULTY_SETTINGS := {
	"mudah": {"enemy_hp_mult": 0.8, "enemy_dmg_mult": 0.7, "xp_mult": 1.2, "gold_mult": 1.2},
	"normal": {"enemy_hp_mult": 1.0, "enemy_dmg_mult": 1.0, "xp_mult": 1.0, "gold_mult": 1.0},
	"keras": {"enemy_hp_mult": 1.3, "enemy_dmg_mult": 1.2, "xp_mult": 0.9, "gold_mult": 0.9},
	"malam": {"enemy_hp_mult": 1.6, "enemy_dmg_mult": 1.5, "xp_mult": 0.8, "gold_mult": 0.8},
}

# Feature 6: Quest Tracker
var active_quests: Array = []
var completed_quests: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_all_settings()


func new_game() -> void:
	player = {
		"name": "Lu Chen",
		"level": 1,
		"xp": 0,
		"xp_next": Data.xp_next(1),
		"max_hp": 120,
		"hp": 120,
		"max_qi": 60,
		"qi": 60,
		"atk": 20,
		"def": 8,
		"spd": 10,
		"gold": 140,
		"inventory": {
			"ramuan_kecil": 2,
			"elixir_qi": 1,
		},
	}
	cleared = []
	flags = {}
	current_node_id = "prologu"
	last_checkpoint = "kamp1"
	visited = ["prologu"]
	is_new_game_plus = false
	legacy_data = {}
	save()


func new_game_plus(carried: Dictionary) -> void:
	"""Start New Game+ with carried legacy from previous completion.
	carried: {carried_xp, inherited_abilities, realm_legacy, completion_count}"""
	new_game()
	is_new_game_plus = true
	legacy_data = carried
	
	# Carry over a portion of XP as a head start (10% of total earned)
	var carried_xp := int(carried.get("carried_xp", 0))
	if carried_xp > 0:
		player["xp"] = int(carried_xp / 10)
		# Grant levels from carried XP
		while int(player["xp"]) >= int(player["xp_next"]):
			player["xp"] = int(player["xp"]) - int(player["xp_next"])
			player["level"] = int(player["level"]) + 1
			player["max_hp"] = int(player["max_hp"]) + 20
			player["max_qi"] = int(player["max_qi"]) + 8
			player["atk"] = int(player["atk"]) + 5
			player["def"] = int(player["def"]) + 2
			player["spd"] = int(player["spd"]) + 2
			player["hp"] = int(player["max_hp"])
			player["qi"] = int(player["max_qi"])
			player["xp_next"] = Data.xp_next(int(player["level"]))
	
	# Inherit one ability (unlock a high-level skill early)
	var inherited: Array = carried.get("inherited_abilities", [])
	if inherited.size() > 0:
		flags["inherited_skill"] = inherited[0]
		# Mark as unlocked regardless of level
		flags["inherited_unlocked"] = true
	
	# Realm legacy: permanent small bonuses
	var realm: Dictionary = carried.get("realm_legacy", {})
	if realm.get("hp_bonus", false):
		player["max_hp"] = int(player["max_hp"]) + 30
		player["hp"] = int(player["max_hp"])
	if realm.get("qi_bonus", false):
		player["max_qi"] = int(player["max_qi"]) + 15
		player["qi"] = int(player["max_qi"])
	if realm.get("gold_bonus", false):
		player["gold"] = int(player["gold"]) + 500
	
	# Completion count for scaling
	flags["ng_plus_count"] = int(carried.get("completion_count", 0)) + 1
	
	save()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	if not parsed.has("player") or typeof(parsed["player"]) != TYPE_DICTIONARY:
		return false
	var p: Dictionary = parsed["player"]
	var required := ["name", "level", "max_hp", "hp", "atk", "def", "spd", "gold", "inventory"]
	for key in required:
		if not p.has(key):
			return false
	player = p
	cleared.clear()
	for id in parsed.get("cleared", []):
		cleared.append(String(id))
	flags = parsed.get("flags", {})
	current_node_id = String(parsed.get("current_node_id", "prologu"))
	last_checkpoint = String(parsed.get("last_checkpoint", "kamp1"))
	visited.clear()
	for id in parsed.get("visited", [current_node_id]):
		visited.append(String(id))
	is_new_game_plus = bool(parsed.get("is_new_game_plus", false))
	legacy_data = parsed.get("legacy_data", {})
	settings = parsed.get("settings", settings)
	battle_log_history = parsed.get("battle_log_history", [])
	active_quests = parsed.get("active_quests", [])
	completed_quests = parsed.get("completed_quests", [])
	player["max_qi"] = int(player.get("max_qi", 60))
	player["qi"] = int(player.get("qi", player["max_qi"]))
	player["xp"] = int(player.get("xp", 0))
	player["xp_next"] = int(player.get("xp_next", Data.xp_next(int(player["level"]))))
	if not player["inventory"] is Dictionary:
		player["inventory"] = {}
	if not player.has("xp"):
		player["xp"] = 0
	if not player.has("xp_next"):
		player["xp_next"] = Data.xp_next(int(player["level"]))
	_apply_all_settings()
	return true


func save() -> void:
	var data := {
		"player": player,
		"cleared": cleared,
		"flags": flags,
		"current_node_id": current_node_id,
		"last_checkpoint": last_checkpoint,
		"visited": visited,
		"is_new_game_plus": is_new_game_plus,
		"legacy_data": legacy_data,
		"settings": settings,
		"battle_log_history": battle_log_history,
		"active_quests": active_quests,
		"completed_quests": completed_quests,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "	"))
		f.close()


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func node_index(id: String) -> int:
	return Data.node_index(id)


func node(id: String) -> Dictionary:
	return Data.node(id)


func all_nodes() -> Array:
	return Data.NODES


func current_node() -> Dictionary:
	return Data.node(current_node_id)


func is_cleared(id: String) -> bool:
	return cleared.has(id)


func mark_cleared(id: String) -> void:
	if not cleared.has(id):
		cleared.append(id)
	if not visited.has(id):
		visited.append(id)
	advance_after_clear()


func advance_after_clear() -> void:
	var idx := Data.node_index(current_node_id)
	if idx < 0:
		return
	var next_id := ""
	for i in range(idx + 1, Data.NODES.size()):
		var candidate: String = Data.NODES[i].id
		if not cleared.has(candidate):
			next_id = candidate
			break
	if next_id == "":
		next_id = current_node_id
	current_node_id = next_id


func node_after_clear(id: String) -> String:
	var idx := Data.node_index(id)
	if idx < 0:
		return ""
	for i in range(idx + 1, Data.NODES.size()):
		var candidate: String = Data.NODES[i].id
		if not cleared.has(candidate):
			return candidate
	return ""


func set_checkpoint(node_id: String) -> void:
	last_checkpoint = node_id
	cleared = _cleared_before(node_id)
	current_node_id = node_id
	save()


func _cleared_before(node_id: String) -> Array[String]:
	var out: Array[String] = []
	var idx := Data.node_index(node_id)
	if idx <= 0:
		return out
	for i in range(idx):
		out.append(Data.NODES[i].id)
	return out


func restore_checkpoint() -> void:
	var idx := Data.node_index(last_checkpoint)
	if idx < 0:
		new_game()
		return
	cleared = _cleared_before(last_checkpoint)
	current_node_id = last_checkpoint
	player["hp"] = player["max_hp"]
	player["qi"] = player["max_qi"]
	save()


func add_exp(amount: int) -> int:
	if player.is_empty():
		return 0
	player["xp"] = int(player["xp"]) + amount
	var levels := 0
	while int(player["xp"]) >= int(player["xp_next"]):
		player["xp"] = int(player["xp"]) - int(player["xp_next"])
		player["level"] = int(player["level"]) + 1
		player["max_hp"] = int(player["max_hp"]) + 20
		player["max_qi"] = int(player["max_qi"]) + 8
		player["atk"] = int(player["atk"]) + 5
		player["def"] = int(player["def"]) + 2
		player["spd"] = int(player["spd"]) + 2
		player["hp"] = int(player["max_hp"])
		player["qi"] = int(player["max_qi"])
		player["xp_next"] = Data.xp_next(int(player["level"]))
		levels += 1
		if levels > 12:
			break
	return levels


func add_gold(amount: int) -> void:
	player["gold"] = int(player["gold"]) + amount


func can_afford(amount: int) -> bool:
	return int(player["gold"]) >= amount


func spend_gold(amount: int) -> bool:
	if not can_afford(amount):
		return false
	player["gold"] = int(player["gold"]) - amount
	return true


func add_item(id: String, count: int = 1) -> void:
	var inv: Dictionary = player["inventory"]
	inv[id] = int(inv.get(id, 0)) + count


func item_count(id: String) -> int:
	return int(player["inventory"].get(id, 0))


func use_item(id: String) -> bool:
	var inv: Dictionary = player["inventory"]
	if int(inv.get(id, 0)) <= 0:
		return false
	inv[id] = int(inv[id]) - 1
	if int(inv[id]) <= 0:
		inv.erase(id)
	return true


func inventory_array() -> Array:
	var out: Array = []
	for id in Data.ITEMS.keys():
		var n := int(player["inventory"].get(id, 0))
		if n > 0:
			out.append({"id": id, "count": n, "def": Data.item(id)})
	return out


func level_title() -> String:
	var lv := int(player.get("level", 1))
	if lv >= 12:
		return "Prajurit Dua Dunia"
	elif lv >= 9:
		return "Pertapa Qi"
	elif lv >= 6:
		return "Pencari Ilmu"
	elif lv >= 3:
		return "Murid Bambu"
	return "Anak Muda"


# =====================================================================
# FEATURE 1: AUTO-SAVE
# =====================================================================

func _on_node_changed(new_id: String) -> void:
	if settings["auto_save"] and new_id != "" and new_id != previous_node_id:
		previous_node_id = new_id
		save()
		print("Auto-saved at node: ", new_id)


# =====================================================================
# FEATURE 2: BATTLE LOG HISTORY
# =====================================================================

var _battle_log_counter := 0

func add_to_battle_log(entry: String) -> void:
	_battle_log_counter += 1
	battle_log_history.append("[%04d] %s" % [_battle_log_counter, entry])
	if battle_log_history.size() > MAX_LOG_HISTORY:
		battle_log_history.pop_front()

func get_battle_log(count: int = 20) -> Array:
	var start = max(0, battle_log_history.size() - count)
	return battle_log_history.slice(start, battle_log_history.size())


# =====================================================================
# FEATURE 5: DIFFICULTY SCALING
# =====================================================================

func get_difficulty_mods() -> Dictionary:
	var mods = DIFFICULTY_SETTINGS[settings["difficulty"]].duplicate()
	var ng_count := int(flags.get("ng_plus_count", 0))
	if ng_count > 0:
		mods["enemy_hp_mult"] *= 1.0 + (ng_count * 0.15)
		mods["enemy_dmg_mult"] *= 1.0 + (ng_count * 0.10)
		mods["xp_mult"] *= 1.0 + (ng_count * 0.05)
		mods["gold_mult"] *= 1.0 + (ng_count * 0.05)
	return mods

func set_difficulty(diff: String) -> void:
	if DIFFICULTY_SETTINGS.has(diff):
		settings["difficulty"] = diff
		# Don't call _apply_setting here to avoid recursion - handled in match
		save()


# =====================================================================
# FEATURE 6: QUEST TRACKER
# =====================================================================

const QUESTS := {
	"penjaga_leluhur": {
		"name": "Penjaga Leluhur",
		"description": "Kalahkan 3 boss elemen berbeda.",
		"type": "defeat_boss",
		"target": {"boss_types": ["api", "air", "tanah", "bambu", "baja"], "count": 3},
		"reward": {"item": "batu_manikam", "xp": 1000}
	},
	"pemburu_roh": {
		"name": "Pemburu Roh",
		"description": "Temui dan kalahkan 5 tipe roh berbeda.",
		"type": "defeat_enemy_type",
		"target": {"element": "spirit", "count": 5},
		"reward": {"item": "esensi_angin", "gold": 500}
	},
	"penjelajah_gua": {
		"name": "Penjelajah Gua",
		"description": "Kunjungi semua area gua.",
		"type": "visit_areas",
		"target": {"areas": ["cave", "temple_interior"], "count": 2},
		"reward": {"skill": "pelangi_qa", "xp": 800}
	},
	"kolektor_bunga": {
		"name": "Kolektor Bunga Bintang",
		"description": "Beli 3 Bunga Bintang.",
		"type": "buy_item",
		"target": {"item": "bunga_bintang", "count": 3},
		"reward": {"item": "air_kehidupan", "gold": 1000}
	},
}

func add_quest(quest_id: String) -> void:
	if not active_quests.has(quest_id) and not completed_quests.has(quest_id):
		active_quests.append(quest_id)
		save()

func update_quest_progress(quest_type: String, data: Dictionary) -> void:
	for qid in active_quests:
		var q: Dictionary = QUESTS[qid]
		if q["type"] == quest_type:
			var target = q["target"]
			var complete := false
			if quest_type == "defeat_boss":
				var count := 0
				for btype in target["boss_types"]:
					if flags.get("defeated_boss_%s" % btype, false):
						count += 1
				complete = count >= target["count"]
			elif quest_type == "defeat_enemy_type":
				var element = target["element"]
				var count = int(flags.get("defeated_%s_count" % element, 0))
				complete = count >= target["count"]
			elif quest_type == "visit_areas":
				var count = 0
				for a in target["areas"]:
					if flags.get("visited_area_%s" % a, false):
						count += 1
				complete = count >= target["count"]
			elif quest_type == "buy_item":
				var bought = int(flags.get("bought_%s_count" % target["item"], 0))
				complete = bought >= target["count"]
			
			if complete:
				complete_quest(qid)

func complete_quest(quest_id: String) -> void:
	if active_quests.has(quest_id):
		active_quests.erase(quest_id)
		completed_quests.append(quest_id)
		var q: Dictionary = QUESTS[quest_id]
		var reward = q["reward"]
		if reward.has("item"):
			add_item(reward["item"], 1)
		if reward.has("xp"):
			add_exp(reward["xp"])
		if reward.has("gold"):
			add_gold(reward["gold"])
		if reward.has("skill"):
			flags["unlocked_skill_%s" % reward["skill"]] = true
		save()
		print("Quest selesai: %s" % q["name"])

func get_active_quests() -> Array:
	var out: Array = []
	for qid in active_quests:
		var q: Dictionary = QUESTS[qid].duplicate()
		q["id"] = qid
		out.append(q)
	return out


# =====================================================================
# FEATURE 10: SETTINGS & ACCESSIBILITY
# =====================================================================

func _apply_all_settings() -> void:
	for key in settings:
		_apply_setting(key, settings[key])

func get_setting(key: String, default=null):
	return settings.get(key, default)

func set_setting(key: String, value) -> void:
	if settings.has(key):
		settings[key] = value
		_apply_setting(key, value)
		save()

func _apply_setting(key: String, value) -> void:
	match key:
		"music_volume":
			Audio.set_music_volume(value)
		"sfx_volume":
			Audio.set_sfx_volume(value)
		"difficulty":
			set_difficulty(value)
		"high_contrast":
			_apply_high_contrast(value)
		"font_size":
			_apply_font_size(value)
		"colorblind_mode":
			_apply_colorblind(value)
		"language":
			_apply_language(value)
		"auto_battle":
			_toggle_auto_battle(value)

func _apply_high_contrast(enabled: bool) -> void:
	# Modify UI theme colors globally
	pass

func _apply_font_size(scale: float) -> void:
	# Scale all font sizes
	pass

func _apply_colorblind(mode: String) -> void:
	# Shift color palette for colorblind accessibility
	pass

func _apply_language(lang: String) -> void:
	# Load different dialogue tables
	pass

func _toggle_auto_battle(enabled: bool) -> void:
	# Enable/disable AI battle mode
	pass