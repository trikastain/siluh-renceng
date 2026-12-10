class_name DialogueScreen
extends Control

signal finished

var lines: Array = []
var index: int = 0
var bg_texture: Texture2D

var _typing: bool = false
var _finished: bool = false
var _type_char: int = 0
var _full_text: String = ""

var _type_timer: Timer
var text_label: Label
var speaker_name: Label
var speaker_title: Label
var seal_label: Label
var hint_label: Label
var continue_button: Button
var root_panel: Panel

const CHARACTERS := {
	"narrator": "一",
	"lu": "辰",
	"qui": "蓮",
	"yang": "瞽",
	"ananda": "僧",
	"jiang": "月",
	"bai": "白",
	"ape": "猿",
	"witch": "菫",
	"knight": "剣",
}


func setup(p_lines: Array, p_bg: Texture2D) -> void:
	lines = p_lines
	bg_texture = p_bg


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	_build()
	if lines.is_empty():
		_finish()
		return
	index = 0
	_show_line()


func _build() -> void:
	var bg := TextureRect.new()
	if bg_texture != null:
		bg.texture = bg_texture
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.82, 0.82, 0.82, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.42)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	# Left-side ink gradient so the text stays legible.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.015, 0.02, 0.025, 0.72))
	grad.set_color(1, Color(0.015, 0.02, 0.025, 0.02))
	grad.set_offset(0, 0.0)
	grad.set_offset(1, 1.0)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 4
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var overlay := TextureRect.new()
	overlay.texture = gt
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	# Falling petals.
	var petals := CPUParticles2D.new()
	var petal_tex := load("res://assets/art/petal.png")
	if petal_tex != null:
		petals.texture = petal_tex
	petals.amount = 22
	petals.lifetime = 14.0
	petals.one_shot = false
	petals.direction = Vector2(0.25, -1)
	petals.spread = 12.0
	petals.gravity = Vector2(8, 10)
	petals.initial_velocity_min = 18.0
	petals.initial_velocity_max = 55.0
	petals.scale_amount_min = 0.35
	petals.scale_amount_max = 0.8
	petals.color = Color(0.92, 0.72, 0.72, 0.55)
	petals.position = Vector2(800, -20)
	add_child(petals)

	# Main scroll.
	root_panel = Panel.new()
	root_panel.position = Vector2(170, 535)
	root_panel.size = Vector2(1260, 330)
	root_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.05, 0.9)
	sb.border_color = Color(0.72, 0.58, 0.34, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	root_panel.add_theme_stylebox_override("panel", sb)
	add_child(root_panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 30
	margin.offset_top = 22
	margin.offset_right = -30
	margin.offset_bottom = -22
	root_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 16)
	vb.add_child(speaker_row)

	var seal := UI.seal(CHARACTERS.get("narrator", "一"), 62)
	seal.size = Vector2(62, 62)
	speaker_row.add_child(seal)
	seal_label = seal.get_child(0) as Label

	var speaker_box := VBoxContainer.new()
	speaker_box.add_theme_constant_override("separation", 0)
	speaker_row.add_child(speaker_box)
	speaker_name = UI.heading("", 27, UI.CREAM)
	speaker_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	speaker_box.add_child(speaker_name)
	speaker_title = UI.label("", 14, UI.MUTED)
	speaker_box.add_child(speaker_title)

	vb.add_child(UI.hsep(Color(0.62, 0.5, 0.3, 0.3), 1))

	text_label = UI.paragraph("", 24, Color("ecdfc4"))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text_label.custom_minimum_size = Vector2(0, 190)
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(text_label)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(bottom_row)
	hint_label = UI.label("Klik / Spasi untuk melanjutkan", 15, UI.MUTED)
	hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(hint_label)
	continue_button = UI.button("Lanjut", 19, "primary", 140)
	continue_button.visible = false
	continue_button.pressed.connect(_advance)
	bottom_row.add_child(continue_button)

	_root_input_guard()

	var petals_timer := Timer.new()
	petals_timer.wait_time = 1.0
	petals_timer.autostart = true
	petals_timer.timeout.connect(func():
		if is_instance_valid(petals):
			petals.emitting = true
	)
	add_child(petals_timer)

	_type_timer = Timer.new()
	_type_timer.wait_time = 0.022
	_type_timer.timeout.connect(_on_type_tick)
	add_child(_type_timer)


func _root_input_guard() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_advance()
			get_viewport().set_input_as_handled()


func _show_line() -> void:
	if index < 0 or index >= lines.size():
		_finish()
		return
	var line: Dictionary = lines[index]
	var who: String = str(line.get("who", "narrator"))
	var sp: Dictionary = Data.speaker(who)
	speaker_name.text = str(sp.get("name", who.to_upper()))
	speaker_name.add_theme_color_override("font_color", sp.get("color", UI.CREAM))
	speaker_title.text = str(sp.get("title", ""))
	if seal_label != null:
		seal_label.text = CHARACTERS.get(who, "一")

	_full_text = str(line.get("text", ""))
	text_label.text = _full_text
	text_label.visible_characters = 0
	_type_char = 0
	_typing = true
	_type_timer.start()

	var is_last := index >= lines.size() - 1
	hint_label.text = "Klik / Spasi untuk melanjutkan" if not is_last else "Selesai"
	continue_button.visible = is_last
	continue_button.text = "Lanjut"
	Audio.hover()


func _on_type_tick() -> void:
	if not _typing:
		_type_timer.stop()
		return
	_type_char += 1
	text_label.visible_characters = mini(_type_char, _full_text.length())
	if _type_char >= _full_text.length():
		_typing = false
		_type_timer.stop()
		text_label.visible_characters = -1


func _advance() -> void:
	if _finished:
		return
	if _typing:
		_typing = false
		_type_timer.stop()
		text_label.visible_characters = -1
		return
	if index < lines.size() - 1:
		index += 1
		_show_line()
	else:
		_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	Audio.click()
	finished.emit()
	await get_tree().create_timer(0.2).timeout
	if is_instance_valid(self):
		queue_free()