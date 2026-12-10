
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
