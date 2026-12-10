class_name StatusScreen
extends Control

## Character sheet, skills and inventory overlay.

signal closed


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.015, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := UI.panel(Color(0.055, 0.06, 0.06, 0.98), Color(0.72, 0.58, 0.34, 0.8), 10, 1)
	panel.position = Vector2(220, 50)
	panel.size = Vector2(1160, 800)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 34)
	margin.add_child(hb)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(440, 0)
	left.add_theme_constant_override("separation", 12)
	hb.add_child(left)

	var p: Dictionary = Game.player
	left.add_child(UI.heading("Status", 42, UI.CREAM))
	left.add_child(UI.label("%s  •  %s" % [p.get("name", "Lu Chen"), Game.level_title()], 20, UI.GOLD_BRIGHT, UI.display_font()))
	var xp_row := HBoxContainer.new()
	xp_row.add_child(UI.label("XP", 14, UI.MUTED))
	var xp_bar := UI.bar(float(p.get("xp", 0)) / float(maxi(1, int(p.get("xp_next", 1)))), UI.GOLD, 12)
	xp_bar.custom_minimum_size = Vector2(300, 12)
	xp_row.add_child(xp_bar)
	xp_row.add_child(UI.label("%d / %d" % [int(p.get("xp", 0)), int(p.get("xp_next", 1))], 14, UI.MUTED))
	left.add_child(xp_row)
	left.add_child(UI.hsep(Color(0.62, 0.5, 0.3, 0.3), 1))

	var stats := [
		["HP", "%d / %d" % [int(p.get("hp", 0)), int(p.get("max_hp", 0))]],
		["Qi", "%d / %d" % [int(p.get("qi", 0)), int(p.get("max_qi", 0))]],
		["Kekuatan", str(int(p.get("atk", 0)))],
		["Pertahanan", str(int(p.get("def", 0)))],
		["Kecepatan", str(int(p.get("spd", 0)))],
		["Gold", str(int(p.get("gold", 0)))],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	for s in stats:
		grid.add_child(UI.label(s[0], 16, UI.MUTED))
		grid.add_child(UI.label(s[1], 18, UI.CREAM, UI.display_font()))
	left.add_child(grid)

	left.add_child(Control.new())
	left.add_child(UI.heading("Persediaan", 28, UI.CREAM))
	var inv := Game.inventory_array()
	if inv.is_empty():
		left.add_child(UI.label("Kau belum membawa apa pun.", 16, UI.MUTED))
	else:
		for e in inv:
			var item: Dictionary = e.get("def", {})
			left.add_child(UI.label("%s  ×%d" % [String(item.get("name", e.get("id", ""))), int(e.get("count", 0))], 17, UI.CREAM))

	left.add_child(Control.new())
	var close_btn := UI.button("KEMBALI", 20, "primary", 260)
	close_btn.pressed.connect(func():
		Audio.click()
		closed.emit()
		queue_free()
	)
	left.add_child(close_btn)

	# Right: skills.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	right.add_child(UI.heading("Keterampilan", 34, UI.CREAM))
	right.add_child(UI.label("Skill terbatas bergantung pada Qi. Pilih dengan bijak.", 15, UI.MUTED))

	for id in Data.SKILLS.keys():
		var s: Dictionary = Data.skill(id)
		var unlocked: bool = true
		if s.has("unlock_level") and int(p.get("level", 1)) < int(s["unlock_level"]):
			unlocked = false
		var row := UI.panel(Color(0.10, 0.105, 0.10, 0.85), Color(0.35, 0.30, 0.22, 0.55), 6, 1)
		var rm := MarginContainer.new()
		rm.add_theme_constant_override("margin_left", 14)
		rm.add_theme_constant_override("margin_top", 8)
		rm.add_theme_constant_override("margin_right", 14)
		rm.add_theme_constant_override("margin_bottom", 8)
		row.add_child(rm)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		rm.add_child(vb)
		var name_row := HBoxContainer.new()
		name_row.add_child(UI.label(String(s.get("name", id)), 20, UI.CREAM, UI.display_font()))
		if not unlocked:
			name_row.add_child(UI.label("  TERKUNCI LEVEL %d" % int(s.get("unlock_level", 1)), 14, UI.DANGER))
		else:
			name_row.add_child(UI.label("  %d Qi" % int(s.get("cost", 0)), 15, UI.GOLD_BRIGHT))
		vb.add_child(name_row)
		vb.add_child(UI.label(String(s.get("desc", "")), 15, UI.MUTED))
		right.add_child(row)