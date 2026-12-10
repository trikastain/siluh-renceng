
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
		b.text = "%s
%d Qi
CD: %d" % [s.get("name", id), int(s.get("cost", 0)), remaining]
		b.disabled = true
	# Decrease cooldowns at turn end

func _end_turn() -> void:
	for key in skill_cooldowns.keys():
		skill_cooldowns[key] -= 1
		if skill_cooldowns[key] <= 0:
			skill_cooldowns.erase(key)
	_refresh_skill_buttons()
