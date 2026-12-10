class_name UI
extends RefCounted

## Shared styling helpers for the whole game.
## Visual language: rice paper, ink black, vermilion seals, aged gold.

const INK := Color("0d0f10")
const INK_SOFT := Color("171b1c")
const PAPER := Color("e8dcc0")
const PAPER_DIM := Color("c9b995")
const CREAM := Color("f2e7cf")
const MUTED := Color("a99c82")
const GOLD := Color("c8a45c")
const GOLD_BRIGHT := Color("e6c87e")
const VERMILION := Color("a33a32")
const VERMILION_DARK := Color("6d2422")
const GREEN := Color("8ea86f")
const CYAN := Color("8fc4c0")
const DANGER := Color("c96a5c")


static var _display_font: Font
static var _body_font: Font
static var _seal_font: Font


static func display_font() -> Font:
	if _display_font == null:
		_display_font = load("res://assets/fonts/CormorantGaramond.ttf")
	return _display_font


static func body_font() -> Font:
	if _body_font == null:
		_body_font = load("res://assets/fonts/SourceSans3.ttf")
	return _body_font


static func seal_font() -> Font:
	if _seal_font == null:
		_seal_font = load("res://assets/fonts/MaShanZheng.ttf")
	return _seal_font


static func label(
	text: String,
	size: int = 18,
	color: Color = CREAM,
	font: Font = null,
	align: int = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func heading(text: String, size: int = 34, color: Color = CREAM) -> Label:
	var l := label(text, size, color, display_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func paragraph(text: String, size: int = 17, color: Color = Color("d8cbb0")) -> Label:
	var l := label(text, size, color, body_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.custom_minimum_size = Vector2(0, 0)
	return l


static func _style(
	bg: Color,
	border: Color,
	radius: int = 8,
	border_width: int = 1,
	shadow: bool = true
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func panel(
	bg: Color = Color("101314", 0.92),
	border: Color = Color(0.62, 0.48, 0.26, 0.55),
	radius: int = 10,
	border_width: int = 1
) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg, border, radius, border_width))
	return p


static func button(text: String, size: int = 20, kind: String = "primary", min_width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", body_font())
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if min_width > 0:
		b.custom_minimum_size = Vector2(min_width, 0)

	var bg := Color("1a1d1e", 0.94)
	var fg := CREAM
	var border := Color(0.55, 0.45, 0.28, 0.75)

	match kind:
		"primary":
			bg = Color("e3d5b6")
			fg = Color("1b1710")
			border = Color(0.78, 0.62, 0.35)
		"secondary":
			bg = Color("191c1d", 0.9)
			fg = Color("e8dcc4")
			border = Color(0.45, 0.38, 0.26, 0.8)
		"ghost":
			bg = Color(0, 0, 0, 0)
			fg = Color("b9ac92")
			border = Color(0, 0, 0, 0)
		"danger":
			bg = Color("4a1b1b")
			fg = Color("f0d8c8")
			border = Color(0.72, 0.36, 0.30)
		"success":
			bg = Color("34442f")
			fg = Color("e9e0c4")
			border = Color(0.55, 0.62, 0.42)
		_:
			pass

	var normal := _style(bg, border, 8, 1)
	var hover := _style(bg.lightened(0.09), border.lightened(0.15), 9, 1)
	var pressed := _style(bg.darkened(0.10), border.darkened(0.10), 7, 1)
	var disabled := _style(Color(0.10, 0.10, 0.10, 0.55), Color(0.22, 0.21, 0.18, 0.6), 8, 1)
	var focus := _style(Color(0, 0, 0, 0), Color(0.85, 0.72, 0.44, 0.9), 8, 2)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg if kind != "primary" else Color("0f0c07"))
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.53, 0.48, 0.8))

	if kind == "primary":
		b.add_theme_color_override("font_hover_color", Color("0f0c07"))
	return b


static func icon(icon_name: String, size: int = 48) -> TextureRect:
	var t := TextureRect.new()
	var path := "res://assets/icons/%s.png" % icon_name
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func seal(character: String, size: int = 54, bg: Color = Color("8f2f2b")) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(size, size)
	var sb := _style(bg, Color(0.92, 0.78, 0.52, 0.85), 4, 1, false)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := label(character, int(size * 0.52), Color("f0e2c4"), seal_font(), HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func bar(fill_ratio: float, color: Color, height: int = 14) -> Bar:
	var b := Bar.new()
	b.value = clampi(fill_ratio, 0.0, 1.0)
	b.max_value = 1.0
	b.fill_color = color
	b.custom_minimum_size = Vector2(0, height)
	return b


static func hsep(color: Color = Color(0.62, 0.5, 0.3, 0.25), height: int = 1) -> Control:
	var c := ColorRect.new()
	c.color = color
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func fit(child: Control, parent: Control) -> void:
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func fade_in(node: Node, duration: float = 0.35) -> void:
	if node is Control:
		var c := node as Control
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_property(c, "modulate:a", 1.0, duration)


static func shake(node: Node, duration: float = 0.35, amount: float = 8.0) -> void:
	if node is Node2D:
		var n := node as Node2D
		var tw := n.create_tween()
		for i in range(6):
			tw.tween_property(n, "position", n.position + Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), duration / 6.0)
		tw.tween_property(n, "position", Vector2.ZERO, duration * 0.6)


class Bar extends Control:
	var value: float = 1.0
	var max_value: float = 1.0
	var fill_color: Color = Color.GREEN
	var bg_color: Color = Color(0.06, 0.07, 0.07, 0.92)
	var border_color: Color = Color(0.65, 0.53, 0.32, 0.8)
	var show_text: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 14)

	func set_values(v: float, m: float, color: Color = Color(0.5, 0.8, 0.5)) -> void:
		max_value = maxf(0.001, m)
		value = clampf(v, 0.0, max_value)
		fill_color = color
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, bg_color, true)
		if max_value > 0.0:
			var w: float = r.size.x * clampf(value / max_value, 0.0, 1.0)
			if w > 0.0:
				draw_rect(Rect2(Vector2.ZERO, Vector2(w, r.size.y)), fill_color, true)
		draw_rect(r, border_color, false, 1.0)
		if show_text:
			pass