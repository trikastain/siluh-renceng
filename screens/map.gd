class_name MapScreen
extends Control

const FinalChoiceScreenScript = preload("res://screens/final_choice_screen.gd")

## The overworld map. Nodes are story beats, battles, camps or the final gate.

class MapPath extends Control:
	var points: Array = []
	var cleared_flags: Array = []

	func _draw() -> void:
		for i in range(points.size() - 1):
			var cleared: bool = i < cleared_flags.size() and cleared_flags[i] and i + 1 < cleared_flags.size() and cleared_flags[i + 1]
			var col := Color(0.62, 0.48, 0.28, 0.85) if cleared else Color(0.42, 0.33, 0.22, 0.42)
			draw_polyline([points[i], points[i + 1]], col, 5 if cleared else 2)
			var steps := 10
			for s in range(1, steps):
				var t := float(s) / float(steps)
				var p: Vector2 = points[i].lerp(points[i + 1], t)
				draw_circle(p, 2.5 if not cleared else 3.0, Color(0.72, 0.56, 0.32, 0.45))
		for i in range(points.size()):
			draw_circle(points[i], 4.0 if i < cleared_flags.size() and cleared_flags[i] else 3.0, Color(0.55, 0.42, 0.24, 0.7))


const NODE_POS := {
	"prologu": Vector2(170, 680),
	"perbatasan": Vector2(320, 610),
	"kamp1": Vector2(450, 660),
	"penjuru": Vector2(610, 560),
	"kabarnya": Vector2(740, 500),
	"semak": Vector2(850, 560),
	"rupa": Vector2(980, 490),
	"jamur": Vector2(1120, 530),
	"kawah": Vector2(1260, 430),
	"kabarnya2": Vector2(1390, 480),
	"pintu": Vector2(1430, 610),
	"biarawati": Vector2(1290, 700),
	"sulur": Vector2(1120, 740),
	"kamp2": Vector2(940, 680),
	"tebing": Vector2(1180, 360),
	"taman": Vector2(1320, 270),
	"penjaga": Vector2(1460, 330),
	"sumur": Vector2(1400, 170),
	"kamp3": Vector2(1240, 210),
	"rawa_masuk": Vector2(1500, 600),
	"rawa_tengah": Vector2(1600, 550),
	"rawa_kamp": Vector2(1650, 480),
	"rawa_boss": Vector2(1550, 400),
	"gurun_masuk": Vector2(1700, 500),
	"gurun_ruin": Vector2(1750, 420),
	"gurun_pusat": Vector2(1800, 350),
	"gurun_kamp": Vector2(1850, 280),
	"gurun_boss": Vector2(1780, 200),
	"puncak_masuk": Vector2(1400, 200),
	"puncak_tengah": Vector2(1300, 150),
	"puncak_guha": Vector2(1200, 100),
	"puncak_boss": Vector2(1100, 80),
	"api_masuk": Vector2(2180, 980),
	"api_cerita": Vector2(2380, 1040),
	"api_kamp": Vector2(2180, 1200),
	"api_boss": Vector2(2380, 1260),
	"bambu_masuk": Vector2(1730, 980),
	"bambu_cerita": Vector2(1930, 1040),
	"bambu_kamp": Vector2(1730, 1200),
	"bambu_boss": Vector2(1930, 1260),
	"kota_masuk": Vector2(1280, 980),
	"kota_cerita": Vector2(1480, 1040),
	"kota_kamp": Vector2(1280, 1200),
	"kota_boss": Vector2(1480, 1260),
	"roh_masuk": Vector2(830, 980),
	"roh_cerita": Vector2(1030, 1040),
	"roh_kamp": Vector2(830, 1200),
	"roh_boss": Vector2(1030, 1260),
	"kristal_masuk": Vector2(2180, 1480),
	"kristal_cerita": Vector2(2380, 1540),
	"kristal_kamp": Vector2(2180, 1700),
	"kristal_boss": Vector2(2380, 1760),
	"hutan_masuk": Vector2(1730, 1480),
	"hutan_cerita": Vector2(1930, 1540),
	"hutan_kamp": Vector2(1730, 1700),
	"hutan_boss": Vector2(1930, 1760),
	"kuil_masuk": Vector2(1280, 1480),
	"kuil_cerita": Vector2(1480, 1540),
	"kuil_kamp": Vector2(1280, 1700),
	"kuil_boss": Vector2(1480, 1760),
	"akhir": Vector2(830, 1540),
}


var selected_id: String = "prologu"
var world: Control
var pan_layer: ColorRect
var dragging := false
var drag_start := Vector2.ZERO
var drag_world := Vector2.ZERO
var panned_for := ""
var node_buttons: Dictionary = {}
var node_marks: Dictionary = {}
var node_glows: Dictionary = {}
var path: MapPath
var bottom_panel: PanelContainer
var detail_name: Label
var detail_kind: Label
var detail_blurb: Label
var detail_meta: Label
var enter_button: Button
var level_label: Label
var gold_label: Label
var hp_bar: UI.Bar
var qi_bar: UI.Bar
var hp_text: Label
var qi_text: Label
var toast_label: Label
var toast_panel: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	selected_id = Game.current_node_id
	_build_background()
	_build_world()
	_build_path()
	_build_nodes()
	_build_topbar()
	_build_bottom()
	_refresh_all()
	_sync_music()
	_pan_to_current()


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/map_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.07, 0.05, 0.18)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var bottom_shade := ColorRect.new()
	bottom_shade.color = Color(0.05, 0.045, 0.035, 0.55)
	bottom_shade.position = Vector2(0, 760)
	bottom_shade.size = Vector2(1600, 140)
	bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_shade)


func _build_world() -> void:
	# The world is larger than the viewport so every region can be panned into view.
	# The pan layer sits below the world: it receives clicks only on empty map space.
	pan_layer = ColorRect.new()
	pan_layer.color = Color(0, 0, 0, 0)
	pan_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pan_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	pan_layer.gui_input.connect(_on_pan_gui_input)
	add_child(pan_layer)

	world = Control.new()
	world.position = Vector2.ZERO
	world.size = Vector2(2560, 1900)
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world)


func _on_pan_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			dragging = mb.pressed
			if mb.pressed:
				drag_start = mb.position
				drag_world = world.position
			accept_event()
	elif event is InputEventMouseMotion and dragging and world != null:
		var mm := event as InputEventMouseMotion
		var vp := get_viewport_rect().size
		var min := Vector2(-(world.size.x - vp.x), -(world.size.y - vp.y))
		world.position = clamp(drag_world + (mm.position - drag_start), min, Vector2.ZERO)
		accept_event()


func _pan_to_current() -> void:
	if world == null:
		return
	var n := Data.node(Game.current_node_id)
	if n.is_empty():
		return
	var pos: Vector2 = NODE_POS.get(String(n.id), Vector2.ZERO)
	var vp := get_viewport_rect().size
	var target := pos - Vector2(vp.x * 0.5, vp.y * 0.48)
	var min := Vector2(-(world.size.x - vp.x), -(world.size.y - vp.y))
	world.position = clamp(target, min, Vector2.ZERO)


func _build_path() -> void:
	path = MapPath.new()
	path.set_anchors_preset(Control.PRESET_FULL_RECT)
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world != null:
		world.add_child(path)
	else:
		add_child(path)


func _build_nodes() -> void:
	var container := Control.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world != null:
		container.size = world.size
		world.add_child(container)
	else:
		add_child(container)
	for n in Data.NODES:
		var id: String = n.id
		var pos: Vector2 = NODE_POS.get(id, Vector2(800, 500))
		var b := Button.new()
		b.position = pos - Vector2(95, 82)
		b.custom_minimum_size = Vector2(190, 164)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.set_corner_radius_all(14)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.08, 0.07, 0.05, 0.35)
		hover.border_color = Color(0.78, 0.64, 0.38, 0.7)
		hover.set_border_width_all(1)
		hover.set_corner_radius_all(14)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.pressed.connect(_select_node.bind(id))
		b.mouse_entered.connect(func():
			Audio.hover()
			_select_node(id)
		)
		container.add_child(b)

		var glow := TextureRect.new()
		glow.texture = load("res://assets/art/glow.png")
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glow.custom_minimum_size = Vector2(180, 180)
		glow.position = Vector2(-90, -90)
		glow.modulate = Color(1.0, 0.82, 0.45, 0.0)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(glow)

		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 8
		box.offset_top = 8
		box.offset_right = -8
		box.offset_bottom = -8
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)

		var icon := UI.icon(str(Data.NODE_ICONS.get(id, "scroll")), 62)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)

		var name_l := UI.label(str(n.name), 15, UI.CREAM)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.custom_minimum_size = Vector2(170, 0)
		box.add_child(name_l)

		var kind_l := UI.label(_kind_label(n.kind), 11, UI.MUTED)
		kind_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(kind_l)

		var dot := ColorRect.new()
		dot.color = UI.GOLD
		dot.custom_minimum_size = Vector2(10, 3)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(dot)

		node_buttons[id] = b
		node_glows[id] = glow
		node_marks[id] = dot

		# A small label with the area name for spatial orientation.
		if id in ["prologu", "kawah", "akhir"]:
			var area_l := UI.label(str(Data.area(int(n.area)).name).to_upper(), 12, Color(0.35, 0.28, 0.18, 0.8))
			area_l.position = pos + Vector2(-60, 66)
			area_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			container.add_child(area_l)


func _build_topbar() -> void:
	var top := UI.panel(Color(0.045, 0.05, 0.05, 0.88), Color(0.62, 0.5, 0.3, 0.5), 8, 1)
	top.position = Vector2(16, 14)
	top.size = Vector2(1568, 74)
	add_child(top)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 8)
	top.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	margin.add_child(hb)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	hb.add_child(left)
	var area_l := UI.label("SIMPAH TIGA  •  PETA", 12, UI.GOLD_BRIGHT)
	left.add_child(area_l)
	var here_l := UI.label("Simpul Awal", 20, UI.CREAM)
	here_l.name = "HereLabel"
	left.add_child(here_l)

	hb.add_child(Control.new())

	var level_box := VBoxContainer.new()
	level_box.custom_minimum_size = Vector2(120, 0)
	level_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(level_box)
	level_box.add_child(UI.label("LEVEL", 11, UI.MUTED))
	level_label = UI.label("1", 20, UI.CREAM, UI.display_font())
	level_box.add_child(level_label)

	hb.add_child(_stat_block("HP", UI.DANGER, 150))
	hb.add_child(_stat_block("QI", UI.CYAN, 150))
	hb.add_child(_stat_block("GOLD", UI.GOLD_BRIGHT, 150, true))

	hb.add_child(Control.new())

	var status_btn := UI.button("STATUS", 16, "secondary", 120)
	status_btn.custom_minimum_size.y = 42
	status_btn.pressed.connect(_open_status)
	hb.add_child(status_btn)
	var save_btn := UI.button("SIMPAN", 16, "secondary", 120)
	save_btn.custom_minimum_size.y = 42
	save_btn.pressed.connect(_save_game)
	hb.add_child(save_btn)
	var menu_btn := UI.button("MENU", 16, "ghost", 100)
	menu_btn.custom_minimum_size.y = 42
	menu_btn.pressed.connect(_to_title)
	hb.add_child(menu_btn)

	_area_label = null
	for c in top.find_children("*", "Label", true, false):
		if c.text == "SIMPAH TIGA  •  PETA":
			_area_label = c
		elif c.text == "Simpul Awal":
			_here_label = c


var _area_label: Label
var _here_label: Label

func _stat_block(title: String, color: Color, width: int, gold: bool = false) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(width, 0)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(UI.label(title, 11, UI.MUTED))
	if title == "HP":
		hp_bar = UI.bar(1.0, color, 10)
		hp_bar.custom_minimum_size = Vector2(width, 10)
		vb.add_child(hp_bar)
		hp_text = UI.label("120 / 120", 12, UI.CREAM)
		vb.add_child(hp_text)
	elif title == "QI":
		qi_bar = UI.bar(1.0, color, 10)
		qi_bar.custom_minimum_size = Vector2(width, 10)
		vb.add_child(qi_bar)
		qi_text = UI.label("60 / 60", 12, UI.CREAM)
		vb.add_child(qi_text)
	else:
		gold_label = UI.label("0", 20, UI.CREAM, UI.display_font())
		vb.add_child(gold_label)
	return vb


func _build_bottom() -> void:
	bottom_panel = UI.panel(Color(0.04, 0.045, 0.045, 0.92), Color(0.68, 0.54, 0.32, 0.7), 8, 1)
	bottom_panel.position = Vector2(250, 786)
	bottom_panel.size = Vector2(1150, 116)
	add_child(bottom_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 12)
	bottom_panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	margin.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	hb.add_child(left)
	detail_name = UI.heading("Pilih simpul", 28, UI.CREAM)
	detail_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	left.add_child(detail_name)
	detail_kind = UI.label("", 12, UI.GOLD_BRIGHT)
	left.add_child(detail_kind)
	detail_blurb = UI.paragraph("", 15, Color("d3c7ad"))
	detail_blurb.custom_minimum_size = Vector2(760, 46)
	left.add_child(detail_blurb)
	detail_meta = UI.label("", 13, UI.MUTED)
	left.add_child(detail_meta)

	enter_button = UI.button("MASUK", 20, "primary", 220)
	enter_button.custom_minimum_size.y = 54
	enter_button.pressed.connect(_enter_selected)
	hb.add_child(enter_button)

	# Toast.
	toast_panel = UI.panel(Color(0.04, 0.045, 0.045, 0.94), Color(0.72, 0.58, 0.34, 0.8), 6, 1)
	toast_panel.position = Vector2(560, 96)
	toast_panel.size = Vector2(480, 48)
	toast_panel.modulate.a = 0.0
	add_child(toast_panel)
	var tm := MarginContainer.new()
	tm.set_anchors_preset(Control.PRESET_FULL_RECT)
	tm.add_theme_constant_override("margin_left", 16)
	tm.add_theme_constant_override("margin_top", 8)
	tm.add_theme_constant_override("margin_right", 16)
	tm.add_theme_constant_override("margin_bottom", 8)
	toast_panel.add_child(tm)
	toast_label = UI.label("", 17, UI.CREAM)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm.add_child(toast_label)


func _refresh_all() -> void:
	if Game.current_node_id != panned_for:
		_pan_to_current()
		panned_for = Game.current_node_id
	_refresh_topbar()
	_refresh_nodes()
	_refresh_details()
	_sync_music()


func _refresh_topbar() -> void:
	var n := Data.node(Game.current_node_id)
	var area := Data.area(int(n.get("area", 0)))
	if _area_label != null:
		_area_label.text = "%s  •  PETA" % str(area.name).to_upper()
	if _here_label != null:
		_here_label.text = str(n.get("name", "Peta"))
	var p: Dictionary = Game.player
	level_label.text = str(int(p.get("level", 1)))
	gold_label.text = str(int(p.get("gold", 0)))
	var hp := int(p.get("hp", 0))
	var max_hp := int(p.get("max_hp", 1))
	hp_bar.set_values(float(hp), float(max_hp), _hp_color(float(hp) / float(max_hp)))
	hp_text.text = "%d / %d" % [hp, max_hp]
	var qi := int(p.get("qi", 0))
	var max_qi := int(p.get("max_qi", 1))
	qi_bar.set_values(float(qi), float(max_qi), UI.CYAN)
	qi_text.text = "%d / %d" % [qi, max_qi]


func _hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color("8fa86a")
	if ratio > 0.25:
		return Color("c8a45c")
	return UI.DANGER


func _sync_music() -> void:
	var n := Data.node(Game.current_node_id)
	var area_index := clampi(int(n.get("area", 0)), 0, Data.AREAS.size() - 1)
	var track := String(Data.area(area_index).get("theme", "area1"))
	if not ResourceLoader.exists("res://assets/audio/music/%s.ogg" % track):
		track = "area1"
	Audio.play_music(track, 1.2)


func _refresh_nodes() -> void:
	var cur := Game.current_node_id
	var cleared_flags: Array = []
	for n in Data.NODES:
		cleared_flags.append(Game.is_cleared(String(n.id)))
	if path != null:
		var pts: Array = []
		for n in Data.NODES:
			pts.append(NODE_POS.get(String(n.id), Vector2.ZERO))
		path.points = pts
		path.cleared_flags = cleared_flags
		path.queue_redraw()
	for n in Data.NODES:
		var id: String = String(n.id)
		var b: Button = node_buttons.get(id)
		if b == null:
			continue
		var cleared: bool = Game.is_cleared(id)
		var is_current: bool = id == cur
		if is_current:
			b.modulate = Color(1, 1, 1, 1)
		elif cleared:
			b.modulate = Color(0.72, 0.70, 0.64, 0.9)
		else:
			b.modulate = Color(0.45, 0.43, 0.40, 0.55)
		var glow: TextureRect = node_glows.get(id)
		if glow != null:
			if is_current:
				glow.modulate = Color(1.0, 0.82, 0.45, 0.42)
			else:
				glow.modulate = Color(1, 1, 1, 0.0)
		var dot: ColorRect = node_marks.get(id)
		if dot != null:
			dot.visible = is_current or cleared
			dot.color = UI.GOLD_BRIGHT if is_current else Color("8ea86f")
		# hover tooltip-like label
		b.tooltip_text = "%s — %s" % [n.name, _kind_label(n.kind)]


func _kind_label(kind: String) -> String:
	match kind:
		"story": return "CERITA"
		"camp": return "KAMP"
		"boss": return "BOSS"
		"final": return "AKHIR"
		_: return "PERTEMPUNGAN"


func _refresh_details() -> void:
	var n := Data.node(selected_id)
	if n.is_empty():
		n = Data.node(Game.current_node_id)
		selected_id = String(n.get("id", ""))
	detail_name.text = str(n.get("name", "Peta"))
	detail_kind.text = _kind_label(String(n.get("kind", "story")))
	detail_blurb.text = str(n.get("blurb", ""))
	var exp := int(n.get("reward_exp", 0))
	var gold := int(n.get("reward_gold", 0))
	match String(n.get("kind", "")):
		"camp":
			detail_meta.text = "Beristirahat, berbelanja dan menyimpan. Menyelesaikan simpul akan melanjutkan perjalanan."
			enter_button.text = "MASUK"
		"story":
			detail_meta.text = "Cerita jalanan. Tidak ada pertempuran."
			enter_button.text = "BACA"
		"boss":
			detail_meta.text = "PERTEMPUNGAN BOSS  •  +%d XP  •  +%d Gold" % [exp, gold]
			enter_button.text = "LAWAN"
		"final":
			detail_meta.text = "AKHIR CERITA  •  Jiang Yue menunggu."
			enter_button.text = "MASUK"
		_:
			detail_meta.text = "PERTEMPUNGAN  •  +%d XP  •  +%d Gold" % [exp, gold]
			enter_button.text = "LAWAN"
	var is_current := selected_id == Game.current_node_id
	var cleared := Game.is_cleared(selected_id)
	if cleared:
		enter_button.text = "SUDAH DILULAH"
		enter_button.disabled = true
	elif not is_current:
		enter_button.text = "TERKUNCI"
		enter_button.disabled = true
	else:
		enter_button.disabled = false


func _select_node(id: String) -> void:
	selected_id = id
	Audio.click()
	_refresh_details()


func _enter_selected() -> void:
	var id := selected_id
	var n := Data.node(id)
	if n.is_empty():
		return
	if Game.is_cleared(id):
		_toast("Simpul ini sudah dilewati.")
		return
	if id != Game.current_node_id:
		_toast("Simpul ini terkunci. Selesaikan jalur sebelumnya.")
		return
	
	# Feature 1: Auto-save when entering a node
	Game._on_node_changed(id)
	
	# Feature 6: Track visited area for quests
	var area_id := String(n.get("area", 0))
	Game.flags["visited_area_%s" % area_id] = true
	Game.update_quest_progress("visit_areas", {})
	
	match String(n.kind):
		"camp":
			_open_camp(n)
		"story":
			_run_story(n)
		_:
			_run_battle(n)


func _select_current() -> void:
	selected_id = Game.current_node_id
	_refresh_details()


func _bg_for_area(area_index: int) -> Texture2D:
	var theme := String(Data.area(area_index).get("theme", "area1"))
	var path_name := "res://assets/art/bg_%s.png" % theme
	if ResourceLoader.exists(path_name):
		return load(path_name)
	return load("res://assets/art/bg_title.png")


func _run_story(n: Dictionary) -> void:
	var id := String(n.id)
	Audio.click()
	var d := DialogueScreen.new()
	d.setup(Data.dialogue(String(n.get("dialogue", ""))), _bg_for_area(int(n.get("area", 0))))
	d.finished.connect(func():
		Game.mark_cleared(id)
		Game.save()
		_select_current()
		_refresh_all()
		_toast("Simpul selesai.")
	)
	add_child(d)


func _run_battle(n: Dictionary) -> void:
	var id := String(n.id)
	Audio.click()
	var b := BattleScreen.new()
	b.node_id = id
	b.is_final = String(n.kind) == "final"
	b.area_index = int(n.get("area", 0))
	b.finished.connect(func(result: Dictionary):
		if bool(result.get("quit", false)):
			get_parent().goto(TitleScreen.new())
			return
		if bool(result.get("escaped", false)):
			Game.save()
			_refresh_all()
			_toast("Kau berhasil keluar dari pertempuran.")
			return
		if bool(result.get("retry", false)):
			Game.player["hp"] = Game.player["max_hp"]
			Game.player["qi"] = Game.player["max_qi"]
			Game.save()
			_refresh_all()
			_run_battle(n)
			return
		if bool(result.get("won", false)):
			Game.mark_cleared(id)
			Game.save()
			_select_current()
			if String(n.kind) == "final":
				var choice := FinalChoiceScreenScript.new()
				choice.chose_ending.connect(func(t: bool) -> void: _show_ending(n, t))
				add_child(choice)
			else:
				_refresh_all()
				_toast("Persembahan: +%d XP, +%d Gold" % [int(result.get("xp", 0)), int(result.get("gold", 0))])
	)
	add_child(b)


func _open_camp(n: Dictionary) -> void:
	var id := String(n.id)
	var camp := CampScreen.new()
	camp.setup(id, str(Data.area(int(n.get("area", 0))).name))
	camp.closed.connect(func():
		Game.mark_cleared(id)
		Game.save()
		_select_current()
		_refresh_all()
		_toast("Simpul kamp selesai.")
	)
	add_child(camp)


func _open_status() -> void:
	Audio.click()
	var s := StatusScreen.new()
	s.closed.connect(func():
		_refresh_topbar()
		_refresh_details()
	)
	add_child(s)


func _save_game() -> void:
	Game.save()
	Audio.click()
	_toast("Perjalanan tersimpan.")


func _to_title() -> void:
	Game.save()
	Audio.click()
	get_parent().goto(TitleScreen.new())


func _show_ending(n: Dictionary, true_ending: bool = false) -> void:
	var e := EndingScreen.new()
	e.setup(Game.player, Data.node("akhir"), true_ending)
	# Route through the root so the ending's own buttons can navigate back to the title.
	get_parent().goto(e)


func _toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	var tw := create_tween()
	tw.tween_property(toast_panel, "modulate:a", 1.0, 0.15)
	tw.tween_interval(2.2)
	tw.tween_property(toast_panel, "modulate:a", 0.0, 0.45)