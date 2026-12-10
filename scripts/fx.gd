class_name Fx
extends RefCounted


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

## Small visual effect helpers. All effects are self-cleaning.

class Slash extends Node2D:
	var t: float = 0.0
	var duration: float = 0.34
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var color: Color = Color(1.0, 0.9, 0.65)

	func _process(delta: float) -> void:
		t = minf(1.0, t + delta / maxf(0.01, duration))
		queue_redraw()
		if t >= 1.0:
			queue_free()

	func _draw() -> void:
		var d := to - from
		var length := d.length()
		if length < 2.0:
			return
		d = d / length
		var base := d.angle()
		for i in range(3):
			var fade := 1.0 - float(i) * 0.22
			var radius := length * (0.72 + 0.12 * float(i))
			var a0 := base - 0.78 + t * 0.55
			var a1 := base + 0.78 - t * 0.55
			draw_arc(from, radius, a0, a1, 28, Color(color, clampf(0.95 - t * 0.8, 0.0, 1.0) * fade), maxf(1.0, 8.0 - float(i) * 2.2))
		draw_line(from, to, Color(color, clampf(0.9 - t * 0.8, 0.0, 1.0)), 3.0)


class Ring extends Node2D:
	var t: float = 0.0
	var duration: float = 0.45
	var radius: float = 90.0
	var color: Color = Color.WHITE
	var width: float = 6.0

	func _process(delta: float) -> void:
		t = minf(1.0, t + delta / maxf(0.01, duration))
		queue_redraw()
		if t >= 1.0:
			queue_free()

	func _draw() -> void:
		var r := radius * (0.25 + t * 0.95)
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(color, (1.0 - t) * 0.9), width * (1.0 - t * 0.7))


static func slash(parent: CanvasItem, from: Vector2, to: Vector2, color: Color = Color(1.0, 0.9, 0.65)) -> void:
	var s := Slash.new()
	s.from = from
	s.to = to
	s.color = color
	parent.add_child(s)


static func ring(parent: CanvasItem, pos: Vector2, color: Color = Color(0.8, 0.95, 1.0), radius: float = 90.0, duration: float = 0.45) -> void:
	var r := Ring.new()
	r.position = pos
	r.color = color
	r.radius = radius
	r.duration = duration
	parent.add_child(r)


static func float_text(parent: CanvasItem, pos: Vector2, text: String, color: Color = Color.WHITE, size: int = 24) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UI.body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(320, 44)
	l.position = pos - Vector2(160, 22)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", pos - Vector2(160, 92), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tw.tween_callback(l.queue_free)


static func burst(parent: CanvasItem, pos: Vector2, color: Color = Color(1.0, 0.85, 0.5), count: int = 18, speed: float = 160.0, lifetime: float = 0.7) -> void:
	var tex_path := "res://assets/art/glow.png"
	if not ResourceLoader.exists(tex_path):
		return
	var p := CPUParticles2D.new()
	p.texture = load(tex_path)
	p.amount = count
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 220)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.75
	p.color = color
	p.position = pos
	p.emitting = true
	parent.add_child(p)
	await _tree().create_timer(lifetime + 0.15).timeout
	if is_instance_valid(p):
		p.queue_free()


static func projectile(parent: CanvasItem, from: Vector2, to: Vector2, color: Color = Color(0.75, 0.95, 1.0), duration: float = 0.38) -> void:
	var tex_path := "res://assets/art/glow.png"
	if not ResourceLoader.exists(tex_path):
		return
	var s := Sprite2D.new()
	s.texture = load(tex_path)
	s.scale = Vector2(0.55, 0.55)
	s.modulate = color
	s.position = from
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "position", to, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	ring(parent, to, color, 64.0, 0.35)
	burst(parent, to, color, 12, 120.0, 0.5)
	await _tree().create_timer(0.15).timeout
	if is_instance_valid(s):
		s.queue_free()