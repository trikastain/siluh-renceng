class_name CampScreen
extends Control

## A small camp/shop overlay used at the camp nodes.

signal closed

var node_id: String = ""
var area_name: String = ""
var rested: bool = false
var rest_button: Button
var rest_label: Label
var shop_box: VBoxContainer
var stats_label: Label
var gold_label: Label
var hp_bar: UI.Bar
var qi_bar: UI.Bar
var toast_label: Label
var shop_scroll: ScrollContainer


func setup(p_node_id: String, p_area_name: String) -> void:
	node_id = p_node_id
	area_name = p_area_name


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.015, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := UI.panel(Color(0.055, 0.06, 0.06, 0.98), Color(0.72, 0.58, 0.34, 0.8), 10, 1)
	panel.position = Vector2(230, 52)
	panel.size = Vector2(1140, 796)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	margin.add_child(hb)

	# Left: hero, rest, save.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(420, 0)
	left.add_theme_constant_override("separation", 14)
	hb.add_child(left)

	var title := UI.heading("Kedai Nanik", 44, UI.CREAM)
	var camp_titles := {"kamp1": "Kedai Nanik", "kamp2": "Kuil Tua", "kamp3": "Kamp Bulan"}
	title.text = camp_titles.get(node_id, "Kedai")
	left.add_child(title)
	left.add_child(UI.label("Di sini waktu berhenti sebentar. Pulihkan diri, beli ramuan, dan catat perjalanan.", 16, UI.MUTED))
	left.add_child(UI.hsep(Color(0.62, 0.5, 0.3, 0.3), 1))

	stats_label = UI.label("", 18, UI.CREAM)
	left.add_child(stats_label)

	hp_bar = UI.bar(1.0, UI.DANGER, 14)
	hp_bar.custom_minimum_size = Vector2(380, 14)
	left.add_child(hp_bar)
	qi_bar = UI.bar(1.0, UI.CYAN, 14)
	qi_bar.custom_minimum_size = Vector2(380, 14)
	left.add_child(qi_bar)
	gold_label = UI.label("", 18, UI.GOLD_BRIGHT, UI.display_font())
	left.add_child(gold_label)

	left.add_child(Control.new())
	left.add_child(UI.heading("Beristirahat", 28, UI.CREAM))
	rest_label = UI.label("", 16, UI.MUTED)
	left.add_child(rest_label)
	rest_button = UI.button("PULIHKAN SEKARANG", 20, "primary", 380)
	rest_button.custom_minimum_size.y = 52
	rest_button.pressed.connect(_rest)
	left.add_child(rest_button)

	left.add_child(Control.new())
	var save_btn := UI.button("SIMPAN PERJALANAN", 18, "secondary", 380)
	save_btn.custom_minimum_size.y = 46
	save_btn.pressed.connect(_save)
	left.add_child(save_btn)

	var exit_btn := UI.button("KELUAR KE PETA", 18, "ghost", 380)
	exit_btn.custom_minimum_size.y = 42
	exit_btn.pressed.connect(_close)
	left.add_child(exit_btn)

	# Right: shop.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	right.add_child(UI.heading("Toko", 32, UI.CREAM))
	right.add_child(UI.label("Semua harga dalam emas. Pertempuran memberi penghasilan dan pengalaman.", 15, UI.MUTED))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 0)
	shop_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)

	shop_box = VBoxContainer.new()
	shop_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_box.custom_minimum_size = Vector2(0, 0)
	shop_box.add_theme_constant_override("separation", 10)
	scroll.add_child(shop_box)

	toast_label = UI.label("", 16, UI.GOLD_BRIGHT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(toast_label)

	_refresh_stats()
	_refresh_shop()
	call_deferred("_reset_shop_scroll")


func _reset_shop_scroll() -> void:
	if shop_scroll != null:
		shop_scroll.scroll_vertical = 0
		shop_scroll.scroll_horizontal = 0


func _refresh_stats() -> void:
	var p: Dictionary = Game.player
	stats_label.text = "%s  •  Level %d  •  %s" % [p.get("name", "Lu Chen"), int(p.get("level", 1)), Game.level_title()]
	hp_bar.set_values(float(p.get("hp", 0)), float(p.get("max_hp", 1)), UI.DANGER)
	qi_bar.set_values(float(p.get("qi", 0)), float(p.get("max_qi", 1)), UI.CYAN)
	gold_label.text = "Gold: %d" % int(p.get("gold", 0))
	if rested:
		rest_label.text = "Kau telah beristirahat. Istirahat lagi dengan biaya 25 emas."
		rest_button.text = "ISTIRAHAT (25G)"
	else:
		rest_label.text = "Istirahat gratis sekali. Semua HP dan Qi dipulihkan."
		rest_button.text = "PULIHKAN (GRATIS)"


func _refresh_shop() -> void:
	for c in shop_box.get_children():
		c.queue_free()
	for id in Data.ITEMS.keys():
		var item: Dictionary = Data.item(id)
		var row := UI.panel(Color(0.10, 0.105, 0.10, 0.9), Color(0.35, 0.30, 0.22, 0.6), 6, 1)
		var row_margin := MarginContainer.new()
		row_margin.add_theme_constant_override("margin_left", 14)
		row_margin.add_theme_constant_override("margin_top", 8)
		row_margin.add_theme_constant_override("margin_right", 14)
		row_margin.add_theme_constant_override("margin_bottom", 8)
		row.add_child(row_margin)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		row_margin.add_child(hb)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		hb.add_child(info)
		info.add_child(UI.label(String(item.get("name", id)), 19, UI.CREAM, UI.display_font()))
		var desc_label := UI.label(String(item.get("desc", "")), 14, UI.MUTED)
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.custom_minimum_size = Vector2(0, 0)
		info.add_child(desc_label)
		info.custom_minimum_size = Vector2(0, 0)
		var price_label := UI.label("%dG" % int(item.get("price", 0)), 18, UI.GOLD_BRIGHT, UI.display_font())
		hb.add_child(price_label)
		var buy := UI.button("BELI", 17, "success", 110)
		buy.disabled = not Game.can_afford(int(item.get("price", 0)))
		buy.pressed.connect(_buy.bind(id))
		hb.add_child(buy)
		shop_box.add_child(row)


func _buy(id: String) -> void:
	var item := Data.item(id)
	var price := int(item.get("price", 0))
	if not Game.can_afford(price):
		_toast("Kau tidak memiliki cukup emas.")
		Audio.click()
		return
	Game.spend_gold(price)
	Game.add_item(id, 1)
	Audio.heal()
	_toast("Beli %s." % String(item.get("name", id)))
	_refresh_stats()
	_refresh_shop()
	call_deferred("_reset_shop_scroll")


func _rest() -> void:
	var cost := 0 if not rested else 25
	if rested and not Game.can_afford(cost):
		_toast("Kau membutuhkan 25 emas untuk istirahat lagi.")
		Audio.click()
		return
	if cost > 0:
		Game.spend_gold(cost)
	Game.player["hp"] = Game.player["max_hp"]
	Game.player["qi"] = Game.player["max_qi"]
	rested = true
	Audio.heal()
	_toast("Kau pulih sepenuhnya." if cost == 0 else "Kau memaafkan lelahnya. Semua kukuh.")
	_refresh_stats()


func _save() -> void:
	Game.save()
	_toast("Perjalanan tersimpan.")
	Audio.click()


func _toast(text: String) -> void:
	toast_label.text = text
	var tw := create_tween()
	tw.tween_property(toast_label, "modulate:a", 1.0, 0.1)
	tw.tween_interval(1.8)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.3)


func _close() -> void:
	Audio.click()
	closed.emit()
	await get_tree().create_timer(0.15).timeout
	if is_instance_valid(self):
		queue_free()