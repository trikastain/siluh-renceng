class_name BattleScreen
extends Control

## Turn-based battle: hero vs one or more enemies, with skills, items, status and a final boss.

signal finished(result: Dictionary)

signal command_ready

const SKILL_ORDER := ["basic", "tiger", "mantra", "moon", "moonlight", "prayer", "guard", "sickle", "tebas", "air_sumur", "starfall", "garuda", "tsunami", "erupsi", "angin_puas", "besi_tebal", "akar_penghisap", "cahaya_fajar", "api_neraka", "hujan_meteor", "bambu_ajaib", "tanah_bertali", "geyser", "badai_debu", "petir_bambu", "pelangi_qa", "magnetik", "lumpuhkan", "regenerasi", "kloning_bayangan", "tekanan_darah", "hujan_air_tawar", "benteng_abadi", "goris_lava", "rongga_naga", "timbang_sejarah", "nyanyian_roh", "ruang_kristal", "mengalir_akar", "mantel_kuil", "fanfar_lava", "derai_bambu", "diam_kuil"]
const ITEM_ORDER := ["ramuan_kecil", "ramuan_besar", "elixir_qi", "bunga_keselamatan", "ramuan_ahli", "kerang_qi", "bunga_bintang", "ramuan_mahkota", "elixir_abadi", "bunga_nirwana", "batu_manikam", "air_kehidupan", "ramuan_racun", "kilat_bambu", "perisai_roh", "minyak_api", "esensi_angin", "kristal_es", "jamur_raksasa", "air_mawar", "totem_pelindung", "kunci_gaib", "ramuan_lava", "bunga_naga", "kerang_roh", "batu_kristal", "minyak_bambu", "es_kristal", "darma_hutan", "kunci_kuil"]

const ENEMY_MOVE_MULT := {
	"slash": 1.0,
	"heavy": 1.65,
	"quick": 0.78,
	"poison": 0.2,
	"stun": 0.28,
	"buff": 0.0,
}

var node_id: String = ""
var is_final := false
var area_index := 0

var player: Unit
var enemies: Array[Unit] = []
var enemy_rows: Dictionary = {}
var battle_name: String = ""
var is_boss := false
var _won := false

var arena: Control
var fx_layer: Node2D
var label_layer: Control
var hero_sprite: TextureRect
var hero_card: PanelContainer
var player_hp_bar: UI.Bar
var player_qi_bar: UI.Bar
var player_name: Label
var hero_status: Label
var log_label: Label
var turn_label: Label
var banner_panel: PanelContainer
var banner_label: Label
var command_root: PanelContainer
var action_row: HBoxContainer
var skill_grid: GridContainer
var item_grid: GridContainer
var skill_scroll: ScrollContainer
var item_scroll: ScrollContainer
var back_button: Button
var mode := "action"
var pending_action: Dictionary = {}
var phase := "intro"
var turn_count := 0
var _defeat_overlay: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	if node_id == "":
		queue_free()
		return
	_setup_units()
	_build_background()
	_build_hud()
	_build_command_ui()
	_build_sprites()
	_refresh_all()
	Audio.play_music("boss" if is_boss else "battle", 0.5)
	Audio.swing()
	_start_combat.call_deferred()


func _setup_units() -> void:
	var data := Data.node(node_id)
	battle_name = "PETEMPUNGAN"
	var p: Dictionary = Game.player
	player = Unit.new(str(p.get("name", "Lu Chen")), int(p.get("hp", 120)), int(p.get("atk", 20)), int(p.get("def", 8)), int(p.get("spd", 10)), true)
	player.max_qi = int(p.get("max_qi", 60))
	player.qi = int(p.get("qi", 60))
	player.sprite = "hero"
	player.facing = 1
	player.boss = false

	# Feature 5: Apply difficulty mods to enemies
	var difficulty_mods := Game.get_difficulty_mods()

	var any_boss := is_final
	for eid in data.get("enemies", []):
		var ed := Data.enemy(String(eid))
		if ed.is_empty():
			continue
		var u := Unit.new(String(ed.get("name", "Musuh")), int(ed.get("hp", 50)), int(ed.get("atk", 10)), int(ed.get("def", 4)), int(ed.get("spd", 8)), false)
		u.enemy_id = String(eid)
		u.sprite = String(ed.get("sprite", "bandit"))
		var tint_val: Variant = ed.get("tint", Color.WHITE)
		if tint_val is Array and tint_val.size() == 3:
			u.tint = Color(float(tint_val[0]), float(tint_val[1]), float(tint_val[2]))
		else:
			u.tint = tint_val
		u.boss = bool(ed.get("boss", false))
		u.exp_reward = int(ed.get("exp", 0))
		u.gold_reward = int(ed.get("gold", 0))
		u.element = String(ed.get("element", "fisik"))
		
		# Apply difficulty scaling
		u.max_hp = int(u.max_hp * difficulty_mods["enemy_hp_mult"])
		u.hp = u.max_hp
		u.atk = int(u.atk * difficulty_mods["enemy_dmg_mult"])
		u.exp_reward = int(u.exp_reward * difficulty_mods["xp_mult"])
		u.gold_reward = int(u.gold_reward * difficulty_mods["gold_mult"])
		
		enemies.append(u)
		if u.boss:
			any_boss = true
	if any_boss:
		battle_name = "BOSS"
	elif enemies.size() > 1:
		battle_name = "SERANGAN BERGABUNG"
	else:
		battle_name = String(enemies[0].display_name) if enemies.size() > 0 else "PETEMPUNGAN"
	is_boss = any_boss


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.texture = _bg_texture(area_index)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.78, 0.78, 0.78, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.42)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var petals := CPUParticles2D.new()
	var petal_tex := load("res://assets/art/petal.png")
	if petal_tex != null:
		petals.texture = petal_tex
	petals.amount = 24
	petals.lifetime = 16.0
	petals.direction = Vector2(0.2, -1)
	petals.spread = 10.0
	petals.gravity = Vector2(6, 8)
	petals.initial_velocity_min = 12.0
	petals.initial_velocity_max = 40.0
	petals.scale_amount_min = 0.3
	petals.scale_amount_max = 0.7
	petals.color = Color(0.92, 0.72, 0.7, 0.45)
	petals.position = Vector2(800, -20)
	add_child(petals)

	fx_layer = Node2D.new()
	add_child(fx_layer)
	label_layer = Control.new()
	label_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	label_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label_layer)


func _bg_texture(index: int) -> Texture2D:
	var path := "res://assets/art/bg_area%d.png" % clampi(index + 1, 1, 4)
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/art/bg_title.png")


func _build_hud() -> void:
	# Top bar.
	var top := UI.panel(Color(0.04, 0.045, 0.045, 0.9), Color(0.62, 0.5, 0.3, 0.55), 8, 1)
	top.position = Vector2(16, 14)
	top.size = Vector2(1568, 66)
	add_child(top)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 6)
	top.add_child(margin)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	margin.add_child(hb)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	hb.add_child(left)
	left.add_child(UI.label("PETEMPUNGAN  •  " + str(Data.area(area_index).name).to_upper(), 12, UI.GOLD_BRIGHT))
	turn_label = UI.label("Giliran 1", 22, UI.CREAM, UI.display_font())
	left.add_child(turn_label)
	hb.add_child(Control.new())
	var right_l := UI.label("Kamu: %s" % String(Game.player.get("name", "Lu Chen")), 18, UI.CREAM, UI.display_font())
	right_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(right_l)

	# Hero card.
	hero_card = UI.panel(Color(0.05, 0.055, 0.055, 0.9), Color(0.68, 0.54, 0.32, 0.7), 8, 1)
	hero_card.position = Vector2(285, 92)
	hero_card.size = Vector2(360, 152)
	add_child(hero_card)
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 16)
	hm.add_theme_constant_override("margin_top", 10)
	hm.add_theme_constant_override("margin_right", 16)
	hm.add_theme_constant_override("margin_bottom", 10)
	hero_card.add_child(hm)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	hm.add_child(hv)
	player_name = UI.label("LU CHEN", 22, UI.CREAM, UI.display_font())
	hv.add_child(player_name)
	hero_status = UI.label("Level %d  •  %s" % [int(Game.player.get("level", 1)), Game.level_title()], 13, UI.MUTED)
	hv.add_child(hero_status)
	player_hp_bar = UI.bar(1.0, UI.DANGER, 14)
	player_hp_bar.custom_minimum_size = Vector2(320, 14)
	hv.add_child(player_hp_bar)
	player_qi_bar = UI.bar(1.0, UI.CYAN, 12)
	player_qi_bar.custom_minimum_size = Vector2(320, 12)
	hv.add_child(player_qi_bar)
	hv.add_child(UI.label("HP  •  QI", 12, UI.MUTED))

	# Log.
	var log_panel := UI.panel(Color(0.04, 0.045, 0.045, 0.82), Color(0.42, 0.35, 0.24, 0.55), 6, 1)
	log_panel.position = Vector2(30, 100)
	log_panel.size = Vector2(240, 360)
	add_child(log_panel)
	var lm := MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 10)
	lm.add_theme_constant_override("margin_top", 8)
	lm.add_theme_constant_override("margin_right", 10)
	lm.add_theme_constant_override("margin_bottom", 8)
	log_panel.add_child(lm)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	lv.add_child(UI.label("CATATAN", 12, UI.GOLD_BRIGHT))
	log_label = UI.label("", 14, Color("d8cbb0"))
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(log_label)

	# Banner.
	banner_panel = UI.panel(Color(0.03, 0.035, 0.035, 0.86), Color(0.82, 0.66, 0.36, 0.9), 6, 1)
	banner_panel.position = Vector2(455, 190)
	banner_panel.size = Vector2(690, 96)
	banner_panel.modulate.a = 0.0
	add_child(banner_panel)
	var bm := MarginContainer.new()
	bm.set_anchors_preset(Control.PRESET_FULL_RECT)
	bm.add_theme_constant_override("margin_top", 12)
	bm.add_theme_constant_override("margin_bottom", 12)
	banner_panel.add_child(bm)
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bm.add_child(bv)
	banner_label = UI.label("PETEMPUNGAN", 34, UI.CREAM, UI.display_font())
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(banner_label)


func _build_command_ui() -> void:
	command_root = UI.panel(Color(0.045, 0.05, 0.05, 0.94), Color(0.72, 0.58, 0.34, 0.8), 8, 1)
	command_root.position = Vector2(250, 700)
	command_root.size = Vector2(1100, 200)
	add_child(command_root)
	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 16)
	cm.add_theme_constant_override("margin_top", 10)
	cm.add_theme_constant_override("margin_right", 16)
	cm.add_theme_constant_override("margin_bottom", 10)
	command_root.add_child(cm)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	cm.add_child(cv)

	action_row = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	cv.add_child(action_row)

	var attack := UI.button("SERANG", 20, "primary", 190)
	attack.custom_minimum_size.y = 52
	attack.pressed.connect(func(): _on_player_action({"type": "attack"}))
	action_row.add_child(attack)
	var skills := UI.button("KETERAMPILAN", 19, "secondary", 230)
	skills.custom_minimum_size.y = 52
	skills.pressed.connect(func(): _set_mode("skills"))
	action_row.add_child(skills)
	var items := UI.button("PESAN", 19, "secondary", 170)
	items.custom_minimum_size.y = 52
	items.pressed.connect(func(): _set_mode("items"))
	action_row.add_child(items)
	var guard := UI.button("PERtahankan", 19, "secondary", 210)
	guard.text = "PERtahankan"
	guard.pressed.connect(func(): _on_player_action({"type": "guard"}))
	action_row.add_child(guard)
	var flee := UI.button("LARI", 19, "ghost", 140)
	flee.custom_minimum_size.y = 52
	flee.pressed.connect(func(): _on_player_action({"type": "flee"}))
	action_row.add_child(flee)

	back_button = UI.button("< KEMBALI", 18, "ghost", 190)
	back_button.visible = false
	back_button.custom_minimum_size.y = 44
	back_button.pressed.connect(func(): _set_mode("action"))
	action_row.add_child(back_button)

	var hint := UI.label("Pilih tindakan. Skill memakai Qi; pesan dapat dipakai kapan saja.", 14, UI.MUTED)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_row.add_child(hint)
	action_row.get_child(action_row.get_child_count() - 1).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	skill_scroll = ScrollContainer.new()
	skill_scroll.custom_minimum_size = Vector2(1060, 120)
	skill_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	skill_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	skill_scroll.visible = false
	cv.add_child(skill_scroll)

	skill_grid = GridContainer.new()
	skill_grid.columns = 4
	skill_grid.add_theme_constant_override("h_separation", 10)
	skill_grid.add_theme_constant_override("v_separation", 8)
	skill_scroll.add_child(skill_grid)

	item_scroll = ScrollContainer.new()
	item_scroll.custom_minimum_size = Vector2(1060, 120)
	item_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	item_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	item_scroll.visible = false
	cv.add_child(item_scroll)

	item_grid = GridContainer.new()
	item_grid.columns = 4
	item_grid.add_theme_constant_override("h_separation", 10)
	item_grid.add_theme_constant_override("v_separation", 8)
	item_scroll.add_child(item_grid)

	_build_skill_buttons()
	_build_item_buttons()
	_set_mode("action")


func _build_skill_buttons() -> void:
	for id in SKILL_ORDER:
		var s := Data.skill(id)
		var elem := String(s.get("element", "fisik"))
		var b := UI.button("%s\n%d Qi" % [s.get("name", id), int(s.get("cost", 0))], 16, "secondary", 245)
		b.custom_minimum_size.y = 70
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tip := String(s.get("desc", ""))
		tip += "\n[Element: %s]" % Data.RESONANCE_NAMES.get(elem, elem)
		if s.has("unlock_level"):
			b.disabled = int(Game.player.get("level", 1)) < int(s["unlock_level"])
			b.tooltip_text = "Terkunci sampai level %d" % int(s["unlock_level"])
		else:
			b.tooltip_text = tip
		b.pressed.connect(_on_skill_pressed.bind(id))
		skill_grid.add_child(b)


func _build_item_buttons() -> void:
	for id in ITEM_ORDER:
		var it := Data.item(id)
		var b := UI.button("%s\n×0" % String(it.get("name", id)), 16, "secondary", 245)
		b.custom_minimum_size.y = 70
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = String(it.get("desc", ""))
		b.pressed.connect(_on_item_pressed.bind(id))
		item_grid.add_child(b)


func _set_mode(new_mode: String) -> void:
	mode = new_mode
	var is_action := new_mode == "action"
	# Hide/show the action row while in a submenu.
	for c in action_row.get_children():
		if c is Button and c != back_button:
			c.visible = is_action
	back_button.visible = not is_action
	skill_scroll.visible = new_mode == "skills"
	item_scroll.visible = new_mode == "items"
	_refresh_skill_buttons()
	_refresh_item_buttons()


func _refresh_skill_buttons() -> void:
	var qi := int(Game.player.get("qi", 0))
	if player != null:
		qi = player.qi
	var level := int(Game.player.get("level", 1))
	var i := 0
	for id in SKILL_ORDER:
		var b: Button = skill_grid.get_child(i)
		i += 1
		var s := Data.skill(id)
		if b == null:
			continue
		var locked := s.has("unlock_level") and level < int(s["unlock_level"])
		b.disabled = locked or qi < int(s.get("cost", 0))
		b.text = "%s\n%d Qi" % [s.get("name", id), int(s.get("cost", 0))]


func _refresh_item_buttons() -> void:
	var i := 0
	for id in ITEM_ORDER:
		var b: Button = item_grid.get_child(i)
		i += 1
		if b == null:
			continue
		var count := Game.item_count(id)
		var it := Data.item(id)
		if String(it.get("type", "")) == "heal":
			b.text = "%s\n×%d  •  %d HP" % [it.get("name", id), count, int(it.get("healing", 0))]
		elif String(it.get("type", "")) == "qi":
			b.text = "%s\n×%d  •  +%d Qi" % [it.get("name", id), count, int(it.get("qi", 0))]
		else:
			b.text = "%s\n×%d" % [it.get("name", id), count]
		b.disabled = count <= 0


func _on_skill_pressed(id: String) -> void:
	if Game.player.get("level", 1) < int(Data.skill(id).get("unlock_level", 1)):
		_toast_local("Skill ini terkunci.")
		return
	Audio.click()
	_on_player_action({"type": "skill", "skill": id})


func _on_item_pressed(id: String) -> void:
	if Game.item_count(id) <= 0:
		Audio.click()
		return
	Audio.click()
	_on_player_action({"type": "item", "item": id})


func _toast_local(text: String) -> void:
	log_label.text = text + "\n" + log_label.text


func _build_sprites() -> void:
	# Ground shadow / arena floor.
	var floor := ColorRect.new()
	floor.color = Color(0.02, 0.02, 0.02, 0.25)
	floor.position = Vector2(120, 650)
	floor.size = Vector2(1360, 40)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)

	hero_sprite = _make_sprite("hero", Vector2(300, 285), 270, 400, Color(0.8, 0.9, 1.0))
	hero_sprite.name = "HeroSprite"
	_add_shadow(Vector2(360, 672), 220, 24)

	var count := enemies.size()
	var spacing := 220.0
	var start_x := 1050.0 - (count - 1) * spacing * 0.5
	for i in range(enemies.size()):
		var u := enemies[i]
		var x := start_x + i * spacing - 110.0
		var sprite := _make_sprite(u.sprite, Vector2(x, 340), 220, 330, u.tint)
		sprite.name = "EnemySprite_%d" % i
		_add_shadow(Vector2(x + 110, 672), 190, 22)
		var card := UI.panel(Color(0.04, 0.045, 0.045, 0.86), Color(u.tint.r, u.tint.g, u.tint.b, 0.8), 6, 1)
		card.position = Vector2(x, 282)
		card.size = Vector2(220, 58)
		add_child(card)
		var cm := MarginContainer.new()
		cm.set_anchors_preset(Control.PRESET_FULL_RECT)
		cm.add_theme_constant_override("margin_left", 10)
		cm.add_theme_constant_override("margin_top", 4)
		cm.add_theme_constant_override("margin_right", 10)
		cm.add_theme_constant_override("margin_bottom", 4)
		card.add_child(cm)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 1)
		cm.add_child(cv)
		var nm := UI.label(String(u.display_name).to_upper(), 15, UI.CREAM, UI.display_font())
		cv.add_child(nm)
		var bar := UI.bar(1.0, Color("b85a4c"), 10)
		bar.custom_minimum_size = Vector2(200, 10)
		cv.add_child(bar)
		enemy_rows[u.get_instance_id()] = {
			"unit": u,
			"sprite": sprite,
			"card": card,
			"bar": bar,
			"name": nm,
			"base_pos": sprite.position,
			"center": sprite.position + sprite.size / 2.0,
		}
	_enemy_count = count


var _enemy_count := 0


func _make_sprite(kind: String, pos: Vector2, w: int, h: int, tint: Color) -> TextureRect:
	var path := "res://assets/art/sprite_%s.png" % kind
	var t := TextureRect.new()
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = pos
	t.size = Vector2(w, h)
	t.modulate = Color(1, 1, 1, 1)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _add_shadow(pos: Vector2, w: int, h: int) -> void:
	var sh := ColorRect.new()
	sh.color = Color(0, 0, 0, 0.35)
	sh.position = pos - Vector2(w / 2, h / 2)
	sh.size = Vector2(w, h)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)


func _refresh_all() -> void:
	_refresh_player()
	for key in enemy_rows.keys():
		var row: Dictionary = enemy_rows[key]
		_refresh_enemy_row(row)


func _refresh_player() -> void:
	if player == null:
		return
	Game.player["max_hp"] = player.max_hp
	Game.player["hp"] = player.hp
	Game.player["max_qi"] = player.max_qi
	Game.player["qi"] = player.qi
	Game.player["atk"] = player.atk
	Game.player["def"] = player.defense
	Game.player["spd"] = player.speed
	player_hp_bar.set_values(float(player.hp), float(player.max_hp), _hp_color(float(player.hp) / float(player.max_hp)))
	player_qi_bar.set_values(float(player.qi), float(player.max_qi), UI.CYAN)
	hero_status.text = "Level %d  •  %s  •  %d HP  •  %d Qi" % [int(Game.player.get("level", 1)), Game.level_title(), player.hp, player.qi]
	turn_label.text = "Giliran %d" % (turn_count + 1)


func _refresh_enemy_row(row: Dictionary) -> void:
	var u: Unit = row["unit"]
	var bar: UI.Bar = row["bar"]
	bar.set_values(float(u.hp), float(u.max_hp), Color("b85a4c") if u.hp > 0 else Color("4a2a2a"))
	var nm: Label = row["name"]
	nm.text = String(u.display_name).to_upper() + ("  (%d)" % u.status_turns("poison") if u.has_status("poison") else "")


func _hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color("8fa86a")
	if ratio > 0.25:
		return Color("d0a45c")
	return UI.DANGER


func _alive_units() -> Array[Unit]:
	var out: Array[Unit] = []
	player.alive = player.hp > 0
	for e in enemies:
		e.alive = e.hp > 0
	if player.alive:
		out.append(player)
	for e in enemies:
		if e.alive:
			out.append(e)
	return out


func _start_combat() -> void:
	_log("Kamu menghadapi: %s" % _enemy_names())
	_show_banner(battle_name, 1.6)
	await get_tree().create_timer(1.7).timeout
	if not is_inside_tree():
		return
	await _run_combat()


func _enemy_names() -> String:
	var names: Array[String] = []
	for e in enemies:
		names.append(String(e.display_name))
	return ", ".join(names)


func _run_combat() -> void:
	while is_inside_tree():
		if not _check_end():
			return
		var order := _alive_units()
		order.sort_custom(func(a: Unit, b: Unit) -> bool:
			if a.speed == b.speed:
				return a.is_player
			return a.speed > b.speed
		)
		for u in order:
			if not u.alive:
				continue
			if not is_inside_tree():
				return
			var st := await _turn_start(u)
			if st == 2:
				if not _check_end():
					return
				continue
			if st == 1:
				continue
			if u == player:
				if not await _player_turn():
					return
			else:
				if not await _enemy_turn(u):
					return
			if not is_inside_tree():
				return
		turn_count += 1
		if turn_count > 500:
			_log("Percobaan selesai tanpa hasil.")
			break
	_refresh_player()


func _turn_start(u: Unit) -> int:
	# 0 = act, 1 = skip, 2 = dead
	if not u.alive:
		return 2
	if u.has_status("stun"):
		_log("%s merasa bingung dan melewatkan giliran." % u.display_name)
		Audio.stun()
		Fx.burst(fx_layer, _unit_center(u), Color(0.85, 0.8, 0.55), 10, 90.0, 0.55)
		return 1
	var poison: int = u.tick_statuses()
	if poison > 0:
		var actual := u.take_damage(poison)
		_log("%s menderita efek: %d damage." % [u.display_name, actual])
		Audio.poison()
		Fx.float_text(label_layer, _unit_center(u), "-%d" % actual, Color("b8e0a0"), 22)
		if not u.alive:
			_log("%s tumbang karena efek." % u.display_name)
			_refresh_enemy_row_for(u)
			return 2
	if u == player:
		u.tick_buff()
		_refresh_player()
	return 0


func _player_turn() -> bool:
	if not player.alive:
		return false
	phase = "player"
	_set_mode("action")
	command_root.visible = true
	pending_action = {}
	await command_ready
	var action := pending_action
	command_root.visible = false
	if action.is_empty():
		return false
	await _resolve_player_action(action)
	_refresh_player()
	return player.alive


func _resolve_player_action(action: Dictionary) -> void:
	match String(action.get("type", "")):
		"attack":
			var target := _target_enemy()
			if target != null:
				await _player_attack(target, Data.skill("basic"))
			else:
				_log("Tidak ada sasaran.")
		"skill":
			await _use_skill(String(action.get("skill", "basic")))
		"item":
			await _use_item(String(action.get("item", "")))
		"guard":
			player.guarding = true
			_log("Kamu menarik diri di belakang pagar Qi. Serangan berikutnya teredam.")
			Audio.magic()
			Fx.ring(fx_layer, _unit_center(player), Color(0.6, 0.9, 1.0), 90.0, 0.4)
		"flee":
			await _try_flee()


func _use_skill(skill_id: String) -> void:
	var s := Data.skill(skill_id)
	if s.is_empty():
		return
	var cost := int(s.get("cost", 0))
	if cost > player.qi:
		_log("Qi tidak cukup untuk %s." % s.get("name", skill_id))
		Audio.click()
		return
	player.qi -= cost
	if skill_id == "basic":
		Audio.swing()
	else:
		Audio.magic()
	match String(s.get("type", "")):
		"heal":
			var amount := int(float(player.max_hp) * float(s.get("heal_pct", 0.0)))
			var healed := player.heal(amount)
			_log("%s memulihkan %d HP." % [player.display_name, healed])
			Fx.burst(fx_layer, _unit_center(player), Color(0.7, 1.0, 0.8), 18, 110.0, 0.7)
			Fx.float_text(label_layer, _unit_center(player) + Vector2(0, -60), "+%d" % healed, Color("b8f0c0"), 24)
		"guard":
			player.guarding = true
			var heal2 := player.heal(int(float(player.max_hp) * float(s.get("self_heal_pct", 0.0))))
			_log("Kamu membentengi diri dalam Qi. +%d HP." % heal2)
			Fx.ring(fx_layer, _unit_center(player), Color(0.65, 0.92, 1.0), 120.0, 0.5)
		_:
			if String(s.get("target", "enemy")) == "all":
				await _skill_all(s, skill_id)
			else:
				var target := _target_enemy()
				if target == null:
					_log("Tidak ada sasaran.")
					return
				await _player_attack(target, s, true)
	_refresh_all()


func _skill_all(s: Dictionary, skill_id: String) -> void:
	var targets := _alive_enemies()
	if targets.is_empty():
		return
	var color := Color(0.85, 0.92, 1.0) if skill_id != "sickle" else Color(0.9, 0.95, 0.8)
	Fx.slash(fx_layer, _unit_center(player), _unit_center(targets[0]), color)
	for i in range(targets.size()):
		var u: Unit = targets[i]
		var dmg := _calc_player_damage(u, s)
		_log("%s memukul %s dengan %s." % [player.display_name, u.display_name, Data.skill(skill_id).get("name", "Sabit Awan")])
		_apply_attack(player, u, dmg, false)
		if i < targets.size() - 1:
			await get_tree().create_timer(0.16).timeout
		var st_chance := float(s.get("stun", 0.0))
		if st_chance > 0.0 and randf() < st_chance:
			u.add_status("stun", 1)
			_log("%s merasa bingung!" % u.display_name)
			Audio.stun()
	_refresh_all()


func _player_attack(target: Unit, s: Dictionary, custom: bool = false) -> void:
	if target == null or not target.alive:
		return
	Audio.swing()
	var from := _unit_center(player)
	var to := _unit_center(target)
	Fx.slash(fx_layer, from, to, Color(1.0, 0.86, 0.55))
	await _lunge(hero_sprite, Vector2(300, 285), Vector2(to.x - 90, to.y - 40), 0.24)
	await get_tree().create_timer(0.12).timeout
	var dmg := _calc_player_damage(target, s)
	if target.guarding:
		dmg = int(dmg * 0.5)
		target.guarding = false
		_log("%s membentuk perisai." % target.display_name)
	_log("%s menyerang %s untuk %d damage." % [player.display_name, target.display_name, dmg])
	_apply_attack(player, target, dmg, true)
	if s.has("stun") and randf() < float(s["stun"]):
		target.add_status("stun", 1)
		_log("%s merasa bingung!" % target.display_name)
		Audio.stun()
		Fx.burst(fx_layer, _unit_center(target), Color(1.0, 0.9, 0.5), 12, 100.0, 0.6)
	_refresh_all()


func _calc_player_damage(target: Unit, s: Dictionary) -> int:
	var mult := float(s.get("mult", 1.0))
	var base := float(player.atk + player.atk_buff) * mult
	var ignore := float(s.get("ignore_def", 0.0))
	var reduction := float(target.defense) * (1.0 - ignore) * 0.65
	var dmg := int(maxf(1.0, base - reduction))
	dmg = int(dmg * randf_range(0.92, 1.08))
	if randf() < float(s.get("crit", 0.0)):
		dmg = int(dmg * 1.65)
	# Qi Resonance: skill element vs enemy element
	var skill_elem := String(s.get("element", "fisik"))
	var enemy_elem := String(target.element)
	var resonance_mult := 1.0
	if Data.RESONANCE_CHART.has(skill_elem) and Data.RESONANCE_CHART[skill_elem].has(enemy_elem):
		resonance_mult = Data.RESONANCE_CHART[skill_elem][enemy_elem]
		dmg = int(dmg * resonance_mult)
		if resonance_mult > 1.15:
			_log("Resonance! %s > %s (%.0f%%)" % [Data.RESONANCE_NAMES.get(skill_elem, skill_elem), Data.RESONANCE_NAMES.get(enemy_elem, enemy_elem), resonance_mult * 100])
			Audio.magic()
			Fx.ring(fx_layer, _unit_center(target), Color(1.0, 0.95, 0.6), 80.0, 0.4)
		elif resonance_mult < 0.85:
			_log("Terhambat: %s < %s (%.0f%%)" % [Data.RESONANCE_NAMES.get(skill_elem, skill_elem), Data.RESONANCE_NAMES.get(enemy_elem, enemy_elem), resonance_mult * 100])
			Audio.poison()
	return maxi(1, dmg)


func _use_item(item_id: String) -> void:
	if not Game.use_item(item_id):
		_log("Kau tidak membawa %s." % Data.item(item_id).get("name", item_id))
		return
	var it := Data.item(item_id)
	match String(it.get("type", "")):
		"heal":
			var amount := int(it.get("healing", 0))
			if amount <= 0:
				amount = int(float(player.max_hp) * float(it.get("heal_pct", 0.0)))
			var healed := player.heal(amount)
			_log("Kamu meminum %s: +%d HP." % [it.get("name", item_id), healed])
			Audio.heal()
			Fx.burst(fx_layer, _unit_center(player), Color(0.8, 1.0, 0.8), 18, 120.0, 0.7)
			Fx.float_text(label_layer, _unit_center(player) + Vector2(0, -60), "+%d" % healed, Color("b8f0c0"), 24)
		"qi":
			var q := int(it.get("qi", 0))
			player.qi = mini(player.max_qi, player.qi + q)
			_log("Kamu meminum %s: +%d Qi." % [it.get("name", item_id), q])
			Audio.magic()
			Fx.ring(fx_layer, _unit_center(player), Color(0.6, 0.9, 1.0), 100.0, 0.5)
		"revive":
			player.hp = int(float(player.max_hp) * float(it.get("heal_pct", 0.65)))
			_log("Kamu bangkit dengan %s." % it.get("name", item_id))
			Audio.heal()
			Fx.burst(fx_layer, _unit_center(player), Color(1.0, 0.9, 0.6), 30, 160.0, 0.9)
		"offense":
			var target := _target_enemy()
			if target == null:
				_log("Tidak ada sasaran.")
				return
			var applied := false
			if it.has("poison_dmg"):
				target.add_status("poison", int(it.get("poison_turns", 3)), int(it.get("poison_dmg", 20)))
				_log("%s memakai %s: keracunan!" % [player.display_name, it.get("name", item_id)])
				applied = true
			if it.has("burn_dmg"):
				target.add_status("burn", int(it.get("burn_turns", 3)), int(it.get("burn_dmg", 20)))
				_log("%s memakai %s: panas!" % [player.display_name, it.get("name", item_id)])
				applied = true
			if it.has("stun_chance") and randf() < float(it.get("stun_chance", 0.0)):
				target.add_status("stun", 1)
				_log("%s membuat %s bingung!" % [player.display_name, target.display_name])
				Audio.stun()
				applied = true
			if it.has("freeze_chance") and randf() < float(it.get("freeze_chance", 0.0)):
				target.add_status("stun", 1)
				_log("%s membekukan %s!" % [player.display_name, target.display_name])
				Audio.stun()
				applied = true
			if not applied:
				_log("%s tidak menemukan efek pada %s." % [player.display_name, it.get("name", item_id)])
			Audio.magic()
		"buff":
			player.apply_buff(
				int(it.get("atk_boost", 0)),
				int(it.get("def_boost", 0)),
				int(it.get("spd_boost", 0)),
				float(it.get("guard_boost", 0.0)),
				float(it.get("dodge_chance", 0.0)),
				int(it.get("turns", -1))
			)
			_log("%s menggunakan %s: buff aktif." % [player.display_name, it.get("name", item_id)])
			Audio.magic()
			Fx.ring(fx_layer, _unit_center(player), Color(0.75, 0.95, 1.0), 130.0, 0.6)
		"special":
			_log("%s belum bisa digunakan di pertempuran." % it.get("name", item_id))
	_refresh_player()


func _try_flee() -> void:
	var chance := 0.55 if enemies.size() <= 1 else 0.4
	if randf() < chance:
		_log("Kamu berhasil menghilang dalam kabut!")
		Audio.flee()
		finished.emit({"won": false, "escaped": true})
		await get_tree().create_timer(0.3).timeout
		queue_free()
	else:
		_log("Kamu gagal melarikan diri!")
		Audio.flee()
		await get_tree().create_timer(0.4).timeout


func _enemy_turn(u: Unit) -> bool:
	if not u.alive or not player.alive:
		return false
	var move := _choose_move(u)
	if move.is_empty():
		return true
	if move.has("stun") and randf() < float(move["stun"]):
		player.add_status("stun", 1)
		_log("%s menyerang hal-hal di sekitarmu; kehilangan kesadaran sebentar!" % u.display_name)
		Audio.stun()
		Fx.burst(fx_layer, _unit_center(player), Color(0.95, 0.85, 0.5), 16, 120.0, 0.6)
		_refresh_player()
		return true
	if move.has("poison"):
		var pdmg := 8 + int(Game.player.get("level", 1)) * 2
		player.add_status("poison", 3, pdmg)
		_log("%s menuangkan liur racun ke arahmu!" % u.display_name)
		Audio.poison()
		Fx.burst(fx_layer, _unit_center(player), Color(0.65, 0.9, 0.55), 18, 100.0, 0.7)
		_refresh_player()
		return true
	if move.has("buff"):
		u.guarding = true
		_log("%s menguatkan diri." % u.display_name)
		Audio.magic()
		_refresh_enemy_row_for(u)
		return true
	if player.dodge_chance > 0.0 and randf() < player.dodge_chance:
		_log("Kau lolos dari serangan %s!" % u.display_name)
		Audio.dodge()
		Fx.burst(fx_layer, _unit_center(player), Color(0.8, 0.95, 1.0), 14, 100.0, 0.6)
		return true
	var dmg := _calc_enemy_damage(u, move)
	_log("%s menyerangmu untuk %d damage." % [u.display_name, dmg])
	Audio.swing()
	var to := _unit_center(player)
	var from := _unit_center(u)
	Fx.slash(fx_layer, from, to, Color(1.0, 0.7, 0.6))
	var enemy_sprite: TextureRect = _row_for(u).get("sprite", null)
	if enemy_sprite != null:
		await _lunge(enemy_sprite, _enemy_center(u), Vector2(to.x - 70, to.y - 40), 0.22)
	await get_tree().create_timer(0.1).timeout
	_apply_attack(u, player, dmg, false)
	_refresh_player()
	if not player.alive:
		_defeat()
		return false
	return true


func _choose_move(u: Unit) -> Dictionary:
	if u.boss and not u.enraged and u.hp_ratio() < 0.5:
		u.enraged = true
		_log("%s memancarkan Qi merah!" % u.display_name)
		Audio.magic()
		Fx.burst(fx_layer, _unit_center(u), Color(1.0, 0.35, 0.25), 30, 180.0, 0.9)
		_refresh_enemy_row_for(u)
	var moves: Array = Data.enemy(u.enemy_id).get("moves", ["slash"])
	if moves.is_empty():
		moves = ["slash"]
	var mid: String = String(moves[randi() % moves.size()])
	var m: float = float(ENEMY_MOVE_MULT.get(mid, 1.0))
	if u.enraged:
		m *= 1.15
	var out := {"mult": float(m)}
	if mid == "heavy":
		out["mult"] = 1.65
		out["stun"] = 0.10
	elif mid == "quick":
		out["mult"] = 0.78
	elif mid == "poison":
		out["mult"] = 0.2
		out["poison"] = true
	elif mid == "stun":
		out["mult"] = 0.28
		out["stun"] = 0.6
	elif mid == "buff":
		out["mult"] = 0.0
		out["buff"] = true
	else:
		out["mult"] = 1.0
	return out


func _calc_enemy_damage(u: Unit, move: Dictionary) -> int:
	var base := float(u.atk) * float(move.get("mult", 1.0))
	var dmg := int(maxf(1.0, base - (float(player.defense) + float(player.def_buff)) * 0.6))
	dmg = int(dmg * randf_range(0.92, 1.08))
	if player.guarding:
		dmg = int(dmg * 0.2 * (1.0 - player.guard_boost))
		player.guarding = false
	return maxi(1, dmg)


func _apply_attack(actor: Unit, target: Unit, dmg: int, player_attack: bool) -> void:
	var actual := target.take_damage(dmg)
	# Flash the correct sprite: the player's hero or the enemy row sprite.
	var hit_sprite: TextureRect = null
	if target == player:
		hit_sprite = hero_sprite
	else:
		var hit_row := _row_for(target)
		hit_sprite = hit_row.get("sprite", null)
	if hit_sprite != null:
		hit_sprite.modulate = Color(4.0, 2.5, 2.5, 1.0)
		var tw := hit_sprite.create_tween()
		tw.tween_property(hit_sprite, "modulate", Color(1, 1, 1, 1), 0.16)
	Fx.float_text(label_layer, _unit_center(target), ("-%d" % actual) if player_attack else ("-%d" % actual), UI.DANGER if player_attack else Color("e0a090"))
	Fx.burst(fx_layer, _unit_center(target), Color(1.0, 0.55, 0.4) if player_attack else Color(0.8, 0.45, 0.4), 8, 90.0, 0.4)
	_audio_hit()
	# screen shake through the arena container
	if is_instance_valid(arena):
		var tw2 := arena.create_tween()
		tw2.tween_property(arena, "position", Vector2(4, -2), 0.05)
		tw2.tween_property(arena, "position", Vector2.ZERO, 0.18)
	if not target.alive:
		_log("%s tumbang." % target.display_name)
		_enemy_death(target)


func _audio_hit() -> void:
	Audio.hit()


func _enemy_death(target: Unit) -> void:
	var row := _row_for(target)
	if row.is_empty():
		return
	var spr: TextureRect = row["sprite"]
	spr.modulate = Color(1, 1, 1, 1)
	var tw := spr.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "modulate:a", 0.0, 0.7)
	tw.tween_property(spr, "scale", Vector2(1.15, 1.15), 0.7)
	Fx.burst(fx_layer, _unit_center(target), Color(0.9, 0.75, 0.55), 34, 210.0, 0.9)
	await get_tree().create_timer(0.75).timeout
	if is_instance_valid(spr):
		spr.visible = false
	_refresh_enemy_row_for(target)
	
	# Feature 6: Track quest progress for enemy defeats
	if target.boss:
		# Track boss defeat by element
		var elem := target.element
		Game.flags["defeated_boss_%s" % elem] = true
		Game.update_quest_progress("defeat_boss", {})
	else:
		# Track regular enemy defeat by element
		var elem := target.element
		var count := int(Game.flags.get("defeated_%s_count" % elem, 0))
		Game.flags["defeated_%s_count" % elem] = count + 1
		Game.update_quest_progress("defeat_enemy_type", {"element": elem})


func _lunge(sprite: TextureRect, from: Vector2, to: Vector2, duration: float) -> void:
	if sprite == null or not is_instance_valid(sprite):
		return
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "position", to, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "position", from, duration * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _unit_center(u: Unit) -> Vector2:
	if u == player:
		return _hero_center()
	var row := _row_for(u)
	if row.is_empty():
		return Vector2.ZERO
	var spr: TextureRect = row["sprite"]
	return spr.position + spr.size / 2.0


func _enemy_center(u: Unit) -> Vector2:
	if u == player:
		return _hero_center()
	return _unit_center(u)


func _hero_center() -> Vector2:
	if hero_sprite == null:
		return Vector2(400, 480)
	return hero_sprite.position + hero_sprite.size / 2.0


func _target_enemy() -> Unit:
	var alive := _alive_enemies()
	if alive.is_empty():
		return null
	alive.sort_custom(func(a: Unit, b: Unit) -> bool:
		return a.hp < b.hp
	)
	return alive[0]


func _alive_enemies() -> Array[Unit]:
	var out: Array[Unit] = []
	for e in enemies:
		if e.alive:
			out.append(e)
	return out


func _row_for(u: Unit) -> Dictionary:
	for key in enemy_rows.keys():
		var row: Dictionary = enemy_rows[key]
		if row["unit"] == u:
			return row
	return {}


func _refresh_enemy_row_for(u: Unit) -> void:
	var row := _row_for(u)
	if not row.is_empty():
		_refresh_enemy_row(row)


func _check_end() -> bool:
	if player == null:
		return false
	if not player.alive:
		_defeat()
		return false
	if _alive_enemies().is_empty():
		_victory()
		return false
	return true


func _victory() -> void:
	phase = "over"
	_won = true
	Audio.victory()
	_log("Kamu menang!")
	var exp := 0
	var gold := 0
	for e in enemies:
		if not e.alive:
			exp += e.exp_reward
			gold += e.gold_reward
			Game.add_gold(e.gold_reward)
			Game.add_item("ramuan_kecil", 1)
	var levels := Game.add_exp(exp)
	_refresh_player()
	Game.save()
	_show_banner("KAMU MENANG", 2.2)
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		finished.emit({"won": true, "xp": exp, "gold": gold, "levels": levels, "node": node_id})
		await get_tree().create_timer(0.2).timeout
		queue_free()


func _defeat() -> void:
	phase = "over"
	_won = false
	Audio.defeat()
	_log("Kamu jatuh...")
	_show_banner("KAMU TUMPAH", 2.0)
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	_show_defeat_overlay()


func _show_defeat_overlay() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.01, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := UI.panel(Color(0.06, 0.05, 0.05, 0.98), Color(0.65, 0.32, 0.28, 0.8), 8, 1)
	panel.position = Vector2(480, 300)
	panel.size = Vector2(640, 330)
	add_child(panel)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 30)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_right", 30)
	m.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(m)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)
	vb.add_child(UI.label("KAMU TUMPAH", 44, UI.DANGER, UI.display_font()))
	vb.add_child(UI.label("Angin berhenti. Kubu ketemu, dan jalan ini masih panjang.", 17, UI.MUTED))
	var retry := UI.button("COBA LAGI", 22, "primary", 340)
	retry.custom_minimum_size.y = 54
	retry.pressed.connect(func():
		Audio.click()
		finished.emit({"won": false, "retry": true, "node": node_id})
		queue_free()
	)
	vb.add_child(retry)
	var menu := UI.button("KE MENU", 20, "ghost", 340)
	menu.pressed.connect(func():
		Audio.click()
		finished.emit({"won": false, "quit": true})
	)
	vb.add_child(menu)


func _show_banner(text: String, duration: float) -> void:
	if banner_panel == null:
		return
	banner_label.text = text
	banner_panel.modulate.a = 1.0
	banner_panel.position = Vector2(455, 190)
	var tw := banner_panel.create_tween()
	tw.tween_property(banner_panel, "modulate:a", 1.0, 0.15)
	tw.tween_interval(duration)
	tw.tween_property(banner_panel, "modulate:a", 0.0, 0.4)


func _log(text: String) -> void:
	if log_label == null:
		return
	var lines: Array = log_label.text.split("\n")
	lines.push_front(text)
	if lines.size() > 8:
		lines.resize(8)
	log_label.text = "\n".join(lines)
	
	# Feature 2: Add to battle log history
	Game.add_to_battle_log(text)


func _on_player_action(action: Dictionary) -> void:
	if phase != "player":
		return
	pending_action = action
	phase = "anim"
	command_root.visible = false
	command_ready.emit()