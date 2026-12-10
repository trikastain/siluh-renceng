#!/usr/bin/env python3
"""Supporting features for Siluh Renceng - 10 QoL/Systems enhancements."""

import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Feature 1: Auto-save on node transition
feature1 = '''
# Feature 1: AUTO-SAVE SYSTEM
# Add to autoload/game.gd

func _on_node_changed(old_id: String, new_id: String) -> void:
	if new_id != "" and new_id != old_id:
		save()
		print("Auto-saved at node: ", new_id)

# In screens/map.gd _refresh_all() or after Game.current_node_id changes:
# Game._on_node_changed(previous_id, Game.current_node_id)
'''

# Feature 2: Battle Log History
feature2 = '''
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
'''

# Feature 3: Skill Cooldown System
feature3 = '''
# Feature 3: SKILL COOLDOWN SYSTEM
# Add to scripts/data.gd SKILLS entries:
# "cooldown": 0,  # turns

# In screens/battle.gd, add to skill data:
var skill_cooldowns: Dictionary = {}

func _on_skill_pressed(skill_id: String) -> void:
	var s := Data.skill(skill_id)
	var cd := int(s.get("cooldown", 0))
	if cd > 0:
		skill_cooldowns[skill_id] = cd
		# Update UI to show cooldown
	_refresh_skill_buttons()

func _refresh_skill_buttons() -> void:
	# ... existing code ...
	var s := Data.skill(id)
	var cd := int(s.get("cooldown", 0))
	if cd > 0 and skill_cooldowns.has(id):
		var remaining := skill_cooldowns[id]
		b.text = "%s\n%d Qi\nCD: %d" % [s.get("name", id), int(s.get("cost", 0)), remaining]
		b.disabled = true
	# Decrease cooldowns at turn end

func _end_turn() -> void:
	for key in skill_cooldowns.keys():
		skill_cooldowns[key] -= 1
		if skill_cooldowns[key] <= 0:
			skill_cooldowns.erase(key)
	_refresh_skill_buttons()
'''

# Feature 4: Enemy Inspect/Codex
feature4 = '''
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
'''

# Feature 5: Difficulty Scaling / NG+ Scaling
feature5 = '''
# Feature 5: DIFFICULTY & NG+ SCALING
# Add to autoload/game.gd

const DIFFICULTY_SETTINGS := {
	"mudah": {"enemy_hp_mult": 0.8, "enemy_dmg_mult": 0.7, "xp_mult": 1.2, "gold_mult": 1.2},
	"normal": {"enemy_hp_mult": 1.0, "enemy_dmg_mult": 1.0, "xp_mult": 1.0, "gold_mult": 1.0},
	"keras": {"enemy_hp_mult": 1.3, "enemy_dmg_mult": 1.2, "xp_mult": 0.9, "gold_mult": 0.9},
	"malam": {"enemy_hp_mult": 1.6, "enemy_dmg_mult": 1.5, "xp_mult": 0.8, "gold_mult": 0.8},
}

var current_difficulty: String = "normal"

func set_difficulty(diff: String) -> void:
	if DIFFICULTY_SETTINGS.has(diff):
		current_difficulty = diff
		save()

func get_difficulty_mods() -> Dictionary:
	var mods = DIFFICULTY_SETTINGS[current_difficulty].duplicate()
	# NG+ scaling
	var ng_count := int(flags.get("ng_plus_count", 0))
	if ng_count > 0:
		mods["enemy_hp_mult"] *= 1.0 + (ng_count * 0.15)
		mods["enemy_dmg_mult"] *= 1.0 + (ng_count * 0.10)
		mods["xp_mult"] *= 1.0 + (ng_count * 0.05)
		mods["gold_mult"] *= 1.0 + (ng_count * 0.05)
	return mods

# In screens/battle.gd _setup_units():
# var mods = Game.get_difficulty_mods()
# u.max_hp = int(u.max_hp * mods["enemy_hp_mult"])
# u.hp = u.max_hp
# u.atk = int(u.atk * mods["enemy_dmg_mult"])
# u.exp_reward = int(u.exp_reward * mods["xp_mult"])
# u.gold_reward = int(u.gold_reward * mods["gold_mult"])
'''

# Feature 6: Quest Tracker / Side Objectives
feature6 = '''
# Feature 6: QUEST / SIDE OBJECTIVE TRACKER
# Add to autoload/game.gd

var active_quests: Array = []
var completed_quests: Array = []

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
		var q := QUESTS[qid]
		if q["type"] == quest_type:
			# Check completion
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
		var q := QUESTS[quest_id]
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
		_log("Quest selesai: %s" % q["name"])
'''

# Feature 7: Crafting System
feature7 = '''
# Feature 7: CRAFTING SYSTEM
# Add to scripts/data.gd

const CRAFTING_RECIPES := {
	"ramuan_besar": {"inputs": {"ramuan_kecil": 3}, "output": {"ramuan_besar": 1}},
	"elixir_qi": {"inputs": {"ramuan_kecil": 2, "kerang_qi": 1}, "output": {"elixir_qi": 1}},
	"bunga_keselamatan": {"inputs": {"bunga_bintang": 1, "ramuan_besar": 1}, "output": {"bunga_keselamatan": 1}},
	"ramuan_mahkota": {"inputs": {"ramuan_besar": 2, "elixir_abadi": 1}, "output": {"ramuan_mahkota": 1}},
	"batu_manikam": {"inputs": {"batu_manikam_shard": 5}, "output": {"batu_manikam": 1}},
	"air_kehidupan": {"inputs": {"air_mawar": 3, "bunga_nirwana": 1}, "output": {"air_kehidupan": 1}},
	"totem_pelindung": {"inputs": {"perisai_roh": 2, "minyak_api": 1}, "output": {"totem_pelindung": 1}},
}

# Add to autoload/game.gd

func can_craft(recipe_id: String) -> bool:
	var recipe = Data.CRAFTING_RECIPES.get(recipe_id, {})
	var inputs = recipe.get("inputs", {})
	for item_id, count in inputs:
		if item_count(item_id) < count:
			return false
	return true

func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe = Data.CRAFTING_RECIPES[recipe_id]
	var inputs = recipe.get("inputs", {})
	var output = recipe.get("output", {})
	for item_id, count in inputs:
		use_item(item_id)  # consumes count
	for item_id, count in output:
		add_item(item_id, count)
	save()
	return true

# Add crafting screen in camp UI
'''

# Feature 8: Fast Travel / Map Teleport
feature8 = '''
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
'''

# Feature 9: Achievement System
feature9 = '''
# Feature 9: ACHIEVEMENT SYSTEM
# Add to autoload/game.gd

var unlocked_achievements: Array = []

const ACHIEVEMENTS := {
	"first_blood": {"name": "Darah Pertama", "desc": "Menangkan pertarungan pertama.", "hidden": false},
	"boss_slayer": {"name": "Penebas Boss", "desc": "Kalahkan 5 boss.", "hidden": false},
	"element_master": {"name": "Penguasa Elemen", "desc": "Trigger 50 resonance.", "hidden": false},
	"hoarder": {"name": "Penimbun", "desc": "Mempunyai 99 item apapun.", "hidden": false},
	"speed_runner": {"name": "Lari Cepat", "desc": "Selesaikan game di bawah 2 jam.", "hidden": true},
	"pacifist": {"name": "Perdamai", "desc": "Selesaikan 10 pertarungan dengan lolos.", "hidden": false},
	"completionist": {"name": "Penyelesaian", "desc": "Buka semua achievement lain.", "hidden": true},
	"ng_plus_veteran": {"name": "Veteran NG+", "desc": "Selesaikan New Game+ 3 kali.", "hidden": false},
	"craft_master": {"name": "Ahli Kraft", "desc": "Craft 20 item berbeda.", "hidden": false},
	"quest_master": {"name": "Penuntut Misi", "desc": "Selesaikan semua quest.", "hidden": false},
}

func unlock_achievement(ach_id: String) -> void:
	if not unlocked_achievements.has(ach_id) and ACHIEVEMENTS.has(ach_id):
		unlocked_achievements.append(ach_id)
		save()
		_log("Achievement terbuka: %s" % ACHIEVEMENTS[ach_id]["name"])
		# Show popup notification

# Check triggers in various places:
# - first battle win -> first_blood
# - boss defeat count -> boss_slayer
# - resonance count -> element_master
# - inventory max -> hoarder
# - playtime < 7200 -> speed_runner
# - flee count -> pacifist
# - NG+ count -> ng_plus_veteran
# - craft variety -> craft_master
# - quest completion -> quest_master
'''

# Feature 10: Settings / Accessibility Options
feature10 = '''
# Feature 10: SETTINGS & ACCESSIBILITY
# Add to autoload/game.gd

var settings := {
	"text_speed": 1.0,      # 0.5 - 2.0
	"auto_battle": false,   # AI plays for you
	"show_damage_numbers": true,
	"screen_shake": true,
	"vibration": false,     # for controllers
	"high_contrast": false, # UI mode
	"font_size": 1.0,       # 0.8 - 1.5
	"colorblind_mode": "none",  # none, protanopia, deuteranopia, tritanopia
	"language": "id",       # id, en
	"music_volume": 0.8,
	"sfx_volume": 0.8,
	"auto_save": true,
	"battle_animations": true,
	"difficulty": "normal",
}

func get_setting(key: String, default=null):
	return settings.get(key, default)

func set_setting(key: String, value) -> void:
	if settings.has(key):
		settings[key] = value
		save()
		_apply_setting(key, value)

func _apply_setting(key: String, value) -> void:
	match key:
		"music_volume": Audio.set_music_volume(value)
		"sfx_volume": Audio.set_sfx_volume(value)
		"high_contrast": _apply_high_contrast(value)
		"font_size": _apply_font_size(value)
		"colorblind_mode": _apply_colorblind(value)
		"language": _apply_language(value)
		"difficulty": set_difficulty(value)
		"auto_battle": _toggle_auto_battle(value)

func _apply_high_contrast(enabled: bool) -> void:
	# Modify UI theme colors
	pass

func _apply_font_size(scale: float) -> void:
	# Scale all font sizes
	pass

func _apply_colorblind(mode: String) -> void:
	# Shift color palette
	pass

func _apply_language(lang: String) -> void:
	# Load different dialogue tables
	pass

# Add Settings menu in title screen and pause menu
'''

# Write all features to a single file
all_features = {
    "feature1_autosave.gd": feature1,
    "feature2_battle_log.gd": feature2,
    "feature3_skill_cooldown.gd": feature3,
    "feature4_enemy_codex.gd": feature4,
    "feature5_difficulty_scaling.gd": feature5,
    "feature6_quest_tracker.gd": feature6,
    "feature7_crafting.gd": feature7,
    "feature8_fast_travel.gd": feature8,
    "feature9_achievements.gd": feature9,
    "feature10_settings.gd": feature10,
}

for fname, content in all_features.items():
    path = os.path.join(ROOT, "scripts", "features", fname)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(content)
    print(f"Created {fname}")

print("All 10 supporting feature templates created in scripts/features/")
