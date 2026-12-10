class_name FinalChoiceScreen
extends Control

signal chose_ending(true_ending: bool)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	_build()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/bg_area3.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.72, 0.72, 0.76, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.03, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var seal := UI.seal("終", 120, Color(0.55, 0.12, 0.10, 0.9))
	seal.position = Vector2(735, 86)
	add_child(seal)

	var eyebrow := UI.label("DITAHAN DI SIMPANG TIGA", 20, UI.GOLD_BRIGHT)
	eyebrow.position = Vector2(600, 238)
	add_child(eyebrow)

	var title := UI.heading("PILIHAN AKHIR", 64, UI.CREAM)
	title.position = Vector2(500, 272)
	add_child(title)

	var line := ColorRect.new()
	line.color = Color(0.78, 0.64, 0.38, 0.7)
	line.position = Vector2(600, 382)
	line.size = Vector2(400, 2)
	add_child(line)

	var body := UI.paragraph(
		"Jiang Yue menundukkan pedangnya. Di depan, hanya ada satu jalan yang bisa Lu Chen ambil: melepas pegangannya, atau tetap menjadi penjaga dendam.",
		22, Color("e5d8bf"))
	body.position = Vector2(330, 404)
	body.size = Vector2(940, 140)
	add_child(body)

	var true_btn := UI.button("MELEPAS PEGANGAN", 22, "primary", 440)
	true_btn.position = Vector2(370, 590)
	true_btn.pressed.connect(func() -> void:
		Audio.click()
		chose_ending.emit(true)
	)
	add_child(true_btn)

	var partial_btn := UI.button("TINGGAL SAYA", 22, "ghost", 440)
	partial_btn.position = Vector2(790, 590)
	partial_btn.pressed.connect(func() -> void:
		Audio.click()
		chose_ending.emit(false)
	)
	add_child(partial_btn)

	var credit := UI.label("Siluh Renceng  •  sebuah cerita wuxia  •  dibuat dengan Godot 4.3", 15, Color(0.75, 0.7, 0.6, 0.8))
	credit.position = Vector2(480, 850)
	add_child(credit)
