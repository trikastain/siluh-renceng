extends Control

## Root screen manager.

var current: Control = null


func _ready() -> void:
	# The root Control is sized explicitly: full-rect anchors alone can still report (0, 0)
	# during the first _ready pass, which makes every full-rect child invisible.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().title = "Siluh Renceng"
	show_title()


func _on_viewport_resized() -> void:
	size = get_viewport_rect().size


func goto(screen: Control) -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = screen
	add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = get_viewport_rect().size


func show_title() -> void:
	goto(preload("res://screens/title.gd").new())
