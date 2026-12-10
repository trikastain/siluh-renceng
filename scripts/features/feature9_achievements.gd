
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
