extends Control

## Headless flow test: title -> MULAI -> map at the prologue node.
## Run: godot --headless --path . res://tools/test_flow.tscn

const Main = preload("res://scripts/main.gd")
const MapScreen = preload("res://screens/map.gd")

func _ready() -> void:
	var main := Main.new()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var title = main.current
	print("TITLE_CURRENT=", title.get_script().resource_path if title != null else "null")

	var start: Button = null
	for c in title.find_children("*", "Button", true, false):
		if String(c.text) == "MULAI":
			start = c
			break
	if start == null:
		print("FLOW_FAIL= MULAI button not found")
		get_tree().quit(1)
		return

	start.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var current = main.current
	print("AFTER_START_CURRENT=", current.get_script().resource_path if current != null else "null")
	print("CURRENT_NODE=", Game.current_node_id)
	var ok := current is MapScreen and String(Game.current_node_id) == "prologu"
	print("FLOW_OK=", ok)
	get_tree().quit(0 if ok else 1)