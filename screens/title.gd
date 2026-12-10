class_name TitleScreen
extends Control

const SETTINGS_PATH := "user://settings.cfg"

var _music_volume := 0.7
var _sfx_volume := 0.8
var _settings_overlay: PanelContainer
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_check: CheckButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_settings()
	_build()
	Audio.play_music("area1", 2.0)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		_music_volume = float(cfg.get_value("audio", "music", _music_volume))
		_sfx_volume = float(cfg.get_value("audio", "sfx", _sfx_volume))
	var fullscreen: bool = bool(cfg.get_value("video", "fullscreen", false))
	if bool(fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Audio.set_music_volume(clampf(_music_volume, 0.0, 1.0))
	Audio.set_sfx_volume(clampf(_sfx_volume, 0.0, 1.0))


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

	# Left ink wash for title legibility.
	var overlay := TextureRect.new()
	overlay.texture = load("res://assets/art/left_shade.png")
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	# add_child(overlay)

	# A soft dark floor for the buttons.
	var floor := ColorRect.new()
	floor.color = Color(0.01, 0.012, 0.015, 0.35)
	floor.position = Vector2(0, 600)
	floor.size = Vector2(1600, 300)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)

	# Falling petals.
	var petals := CPUParticles2D.new()
	var petal_tex := load("res://assets/art/petal.png")
	if petal_tex != null:
		petals.texture = petal_tex
	petals.amount = 34
	petals.lifetime = 18.0
	petals.direction = Vector2(0.3, -1)
	petals.spread = 8.0
	petals.gravity = Vector2(10, 12)
	petals.initial_velocity_min = 16.0
	petals.initial_velocity_max = 55.0
	petals.scale_amount_min = 0.4
	petals.scale_amount_max = 0.9
	petals.color = Color(0.94, 0.72, 0.72, 0.6)
	petals.position = Vector2(800, -30)
	add_child(petals)

	# Watermark seal.
	var watermark := UI.seal("刃", 300, Color(0.55, 0.12, 0.10, 0.10))
	watermark.position = Vector2(1080, 560)
	watermark.pivot_offset = Vector2(150, 150)
	watermark.scale = Vector2(2.2, 2.2)
	watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(watermark)

	# Title block.
	var eyebrow := UI.label("SEBUAH CERITA WUXIA", 18, UI.GOLD_BRIGHT)
	eyebrow.position = Vector2(122, 142)
	add_child(eyebrow)

	var title1 := UI.heading("SILUH", 136, UI.CREAM)
	title1.position = Vector2(112, 172)
	add_child(title1)

	var title2 := UI.heading("RENCEng", 104, UI.GOLD_BRIGHT)
	title2.position = Vector2(118, 306)
	add_child(title2)

	var zh := UI.label("一刃轻吟", 44, Color("cdbd9c"), UI.seal_font())
	zh.position = Vector2(124, 424)
	add_child(zh)

	var line := ColorRect.new()
	line.color = Color(0.78, 0.64, 0.38, 0.7)
	line.position = Vector2(124, 486)
	line.size = Vector2(330, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)

	var subtitle := UI.paragraph("Sebuah cerita tentang luka, pahman, dan kekuatan yang tak terlihat.", 20, Color("d9ccb1"))
	subtitle.position = Vector2(122, 506)
	subtitle.size = Vector2(560, 110)
	add_child(subtitle)

	# Buttons.
	var buttons := VBoxContainer.new()
	buttons.position = Vector2(122, 666)
	buttons.custom_minimum_size = Vector2(360, 0)
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)

	var new_btn := UI.button("MULAI", 24, "primary", 340)
	new_btn.custom_minimum_size.y = 54
	new_btn.pressed.connect(_new_game)
	buttons.add_child(new_btn)

	var continue_btn := UI.button("LANJUT", 22, "secondary", 340)
	continue_btn.custom_minimum_size.y = 50
	continue_btn.disabled = not Game.has_save()
	continue_btn.tooltip_text = "Lanjut dari titik simpan terakhir"
	continue_btn.pressed.connect(_continue_game)
	buttons.add_child(continue_btn)

	var settings_btn := UI.button("PENGATURAN", 20, "ghost", 340)
	settings_btn.custom_minimum_size.y = 44
	settings_btn.pressed.connect(_open_settings)
	buttons.add_child(settings_btn)

	var quit_btn := UI.button("KELUAR", 20, "ghost", 340)
	quit_btn.custom_minimum_size.y = 44
	quit_btn.pressed.connect(func():
		Audio.click()
		get_tree().quit()
	)
	buttons.add_child(quit_btn)

	var credits := UI.label("Seni & suara asli untuk game ini  •  Font: Cormorant, Lato, Ma Shan Zheng (OFL)", 14, Color(0.72, 0.68, 0.58, 0.8))
	credits.position = Vector2(122, 868)
	add_child(credits)

	var version := UI.label("v1.0  •  Godot 4.3", 14, Color(0.72, 0.68, 0.58, 0.6))
	version.position = Vector2(1380, 868)
	add_child(version)



func _new_game() -> void:
	Audio.click()
	Game.new_game()
	_play_prologue(false)


func _continue_game() -> void:
	Audio.click()
	if not Game.load_game():
		return
	if Game.current_node_id == "prologu" and not Game.is_cleared("prologu"):
		_play_prologue(true)
	else:
		get_parent().goto(MapScreen.new())


func _play_prologue(is_continue: bool) -> void:
	var main := get_parent()
	var d := DialogueScreen.new()
	d.setup(Data.dialogue("prologu"), load("res://assets/art/bg_title.png"))
	d.finished.connect(func():
		Game.mark_cleared("prologu")
		main.goto(MapScreen.new())
	)
	add_child(d)


func _open_settings() -> void:
	Audio.click()
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_settings_overlay.visible = true
		_settings_overlay.modulate.a = 0.0
		var tw := _settings_overlay.create_tween()
		tw.tween_property(_settings_overlay, "modulate:a", 1.0, 0.18)
		return

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.015, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP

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
	vb.add_child(UI.label("Musik dan efek suara dapat diubah kapan saja.", 16, UI.MUTED))
	vb.add_child(UI.hsep(Color(0.62, 0.5, 0.3, 0.3), 1))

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
	add_child(dim)

	_music_slider.value_changed.connect(func(v):
		_music_volume = float(v)
		Audio.set_music_volume(_music_volume)
		_save_settings()
	)
	_sfx_slider.value_changed.connect(func(v):
		_sfx_volume = float(v)
		Audio.set_sfx_volume(_sfx_volume)
		_save_settings()
	)
	_fullscreen_check.toggled.connect(func(on: bool):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		_save_settings()
	)
	_settings_overlay.modulate.a = 1.0


func _close_settings() -> void:
	Audio.click()
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_settings_overlay.queue_free()
		_settings_overlay = null
	_save_settings()