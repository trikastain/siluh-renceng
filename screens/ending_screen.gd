class_name EndingScreen
extends Control

signal closed

var player: Dictionary = {}
var true_ending := false


func setup(p_player: Dictionary, _node: Dictionary, is_true_ending: bool = false) -> void:
	player = p_player
	true_ending = is_true_ending


func _ready() -> void:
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
	shade.color = Color(0.015, 0.02, 0.03, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var seal := UI.seal("終", 120, Color(0.55, 0.12, 0.10, 0.9))
	seal.position = Vector2(735, 90)
	add_child(seal)

	var eyebrow := UI.label("SEBUAH KESIMPULAN", 20, UI.GOLD_BRIGHT)
	eyebrow.position = Vector2(560, 245)
	add_child(eyebrow)

	var title := UI.heading("SILUH RENCENG", 76, UI.CREAM)
	title.position = Vector2(410, 280)
	add_child(title)

	var line := ColorRect.new()
	line.color = Color(0.78, 0.64, 0.38, 0.7)
	line.position = Vector2(600, 390)
	line.size = Vector2(400, 2)
	add_child(line)

	var panel := Panel.new()
	panel.position = Vector2(300, 420)
	panel.size = Vector2(1000, 280)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.04, 0.045, 0.82)
	sb.border_color = Color(0.68, 0.54, 0.32, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 36
	margin.offset_top = 22
	margin.offset_right = -36
	margin.offset_bottom = -22
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	if true_ending:
		vb.add_child(UI.paragraph("Lu Chen melepas pegangan pedangnya. Bulan terbentang seperti air yang tenang, dan di bawahnya, Jiang Yue menurunkan senjatanya.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("\"Kau datang untuk membunuh aku?\" tanya pria itu.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("\"Tidak. Aku datang untuk pulang.\"", 19, UI.GOLD_BRIGHT))
		vb.add_child(UI.paragraph("Mereka menutup lingkaran itu bersama, tanpa pedang, tanpa nama. Kini Lu Chen bukan penjaga dendam; ia adalah satu dari banyak yang memilih melanjutkan.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("Di atas Simpang Tiga, angin bertiup. Dan untuk pertama kalinya dalam tiga puluh tahun, tidak ada yang perlu ditunggu.", 19, Color("e5d8bf")))
	else:
		vb.add_child(UI.paragraph("Lu Chen menusuk Jiang Yue sampai hilang. Pedang itu menghangat di tangannya, tetapi pendakian tidak selesai.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("Simpang Tiga menjadi kosong. Banyak prajurit yang menunggu di atas bukit tidak kembali.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("Ia membakar nama-nama itu di dalam hati. Dari malam itu, Lu Chen bukan lagi seorang pulang; ia hanya penjaga nanti.", 19, Color("e5d8bf")))
		vb.add_child(UI.paragraph("Dan di ketinggian, bulan masih sama. Meskipun ia tidak lagi menurunkan senjatanya untuk sesama.", 19, Color("e5d8bf")))


	var stats := UI.label("Level %d  •  %d Gold  •  Cerita selesai" % [int(player.get("level", 1)), int(player.get("gold", 0))], 20, UI.GOLD_BRIGHT, UI.display_font())
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.position = Vector2(450, 720)
	stats.size = Vector2(700, 30)
	add_child(stats)

	var btn_y := 780
	if true_ending:
		# Calculate legacy for NG+
		var total_xp := 0
		for lv in range(1, int(player.get("level", 1)) + 1):
			total_xp += Data.xp_next(lv)
		total_xp += int(player.get("xp", 0))
		
		var carried := {
			"carried_xp": total_xp,
			"inherited_abilities": ["starfall"],
			"realm_legacy": {"hp_bonus": true, "qi_bonus": true, "gold_bonus": true},
			"completion_count": int(Game.flags.get("ng_plus_count", 0)),
		}
		
		var ng_plus := UI.button("NEW GAME+", 22, "success", 280)
		ng_plus.position = Vector2(470, btn_y)
		ng_plus.pressed.connect(func():
			Audio.click()
			Game.new_game_plus(carried)
			get_parent().goto(TitleScreen.new())
		)
		add_child(ng_plus)
		btn_y += 50
		
		var ng_label := UI.label("Warisan dibawa: XP, HP+Qi bonus, skill Starfall terbuka awal", 16, UI.GOLD_BRIGHT)
		ng_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ng_label.position = Vector2(350, btn_y + 8)
		ng_label.size = Vector2(900, 24)
		add_child(ng_label)
		btn_y += 30

	var again := UI.button("MULAI LAGI", 22, "primary", 280)
	again.position = Vector2(470, btn_y)
	again.pressed.connect(func():
		Audio.click()
		Game.new_game()
		get_parent().goto(TitleScreen.new())
	)
	add_child(again)

	var menu := UI.button("KE MENU", 20, "ghost", 220)
	menu.position = Vector2(790, 786)
	menu.pressed.connect(func():
		Audio.click()
		Game.save()
		get_parent().goto(TitleScreen.new())
	)
	add_child(menu)

	var credit := UI.label("Siluh Renceng  •  sebuah cerita wuxia  •  dibuat dengan Godot 4.3", 15, Color(0.75, 0.7, 0.6, 0.8))
	credit.position = Vector2(480, 850)
	add_child(credit)