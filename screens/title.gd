class_name TitleScreen
extends Control

const SETTINGS_PATH := "user://settings.cfg"

var _music_volume := 0.7
var _sfx_volume := 0.8
var _settings_overlay: PanelContainer
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_check: CheckButton
var _settings_dim: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_settings()
	_build()
	var audio = get_node("/root/Audio")
	if audio:
		audio.play_music("area1", 2.0)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		_music_volume = float(cfg.get_value("audio", "music", _music_volume))
		_sfx_volume = float(cfg.get_value("audio", "sfx", _sfx_volume))
	var fullscreen: bool = bool(cfg.get_value("video", "fullscreen", false))
	if bool(fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var audio = get_node("/root/Audio")
	if audio:
		audio.set_music_volume(clampf(_music_volume, 0.0, 1.0))
		audio.set_sfx_volume(clampf(_sfx_volume, 0.0, 1.0))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", _music_volume)
	cfg.set_value("audio", "sfx", _sfx_volume)
	cfg.set_value("video", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	cfg.save(SETTINGS_PATH)


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/bg_title.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(1, 1, 1, 1)
	add_child(bg)

	var credits := UI.label("Test credits", 14, Color(0.72, 0.68, 0.58, 0.8))
	credits.position = Vector2(122, 868)
	add_child(credits)

	var version := UI.label("v1.0  •  Godot 4.3", 14, Color(0.72, 0.68, 0.58, 0.6))
	version.position = Vector2(1380, 868)
	add_child(version)

	# Main menu.
	var menu := VBoxContainer.new()
	menu.position = Vector2(620, 560)
	menu.custom_minimum_size = Vector2(360, 0)
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)

	var start := UI.button("MULAI", 26, "primary", 360)
	start.custom_minimum_size.y = 64
	start.pressed.connect(_new_game)
	menu.add_child(start)

	var continue_btn := UI.button("LANJUT", 22, "secondary", 360)
	continue_btn.custom_minimum_size.y = 56
	continue_btn.disabled = not FileAccess.file_exists("user://siluh_save.json")
	continue_btn.pressed.connect(_continue_game)
	menu.add_child(continue_btn)

	var settings_btn := UI.button("PENGATURAN", 20, "ghost", 360)
	settings_btn.custom_minimum_size.y = 48
	settings_btn.pressed.connect(_open_settings)
	menu.add_child(settings_btn)

	# Settings overlay
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.015, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	add_child(dim)
	_settings_dim = dim

	_settings_overlay = PanelContainer.new()
	_settings_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_settings_overlay.custom_minimum_size = Vector2(760, 0)
	_settings_overlay.modulate.a = 0.0
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 28)
	_settings_overlay.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	vb.add_child(UI.heading("Pengaturan", 40, UI.CREAM))

	var music_row := HBoxContainer.new()
	music_row.add_child(UI.label("Musik", 18, UI.CREAM))
	music_row.custom_minimum_size = Vector2(0, 0)
	music_row.add_child(Control.new())
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.01
	_music_slider.value = _music_volume
	_music_slider.custom_minimum_size = Vector2(360, 28)
	music_row.add_child(_music_slider)
	vb.add_child(music_row)

	var sfx_row := HBoxContainer.new()
	sfx_row.add_child(UI.label("Efek", 18, UI.CREAM))
	sfx_row.add_child(Control.new())
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.01
	_sfx_slider.value = _sfx_volume
	_sfx_slider.custom_minimum_size = Vector2(360, 28)
	sfx_row.add_child(_sfx_slider)
	vb.add_child(sfx_row)

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.text = "Layar penuh"
	_fullscreen_check.add_theme_font_override("font", UI.body_font())
	_fullscreen_check.add_theme_font_size_override("font_size", 18)
	_fullscreen_check.add_theme_color_override("font_color", UI.CREAM)
	_fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	vb.add_child(_fullscreen_check)

	vb.add_child(Control.new())
	var close_btn := UI.button("Kembali", 20, "primary", 240)
	close_btn.pressed.connect(_close_settings)
	vb.add_child(close_btn)

	dim.add_child(_settings_overlay)

	_music_slider.value_changed.connect(func(v):
		_music_volume = float(v)
		var audio = get_node("/root/Audio")
		if audio:
			audio.set_music_volume(_music_volume)
		_save_settings()
	)
	_sfx_slider.value_changed.connect(func(v):
		_sfx_volume = float(v)
		var audio = get_node("/root/Audio")
		if audio:
			audio.set_sfx_volume(_sfx_volume)
		_save_settings()
	)
	_fullscreen_check.toggled.connect(func(on: bool):
		_save_settings()
	)


func _new_game() -> void:
	var audio = get_node("/root/Audio")
	if audio:
		audio.click()
	Game.new_game()
	get_parent().goto(MapScreen.new())


func _continue_game() -> void:
	var audio = get_node("/root/Audio")
	if audio:
		audio.click()
	if not Game.load_game():
		return
	get_parent().goto(MapScreen.new())


func _open_settings() -> void:
	var audio = get_node("/root/Audio")
	if audio:
		audio.click()
	if _settings_dim != null:
		_settings_dim.visible = true
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_settings_overlay.modulate.a = 0.0
		var tw := _settings_overlay.create_tween()
		tw.tween_property(_settings_overlay, "modulate:a", 1.0, 0.18)


func _close_settings() -> void:
	var audio = get_node("/root/Audio")
	if audio:
		audio.click()
	if _settings_dim != null:
		_settings_dim.visible = false
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_settings_overlay.modulate.a = 0.0
	_save_settings()
