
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
