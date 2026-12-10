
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
