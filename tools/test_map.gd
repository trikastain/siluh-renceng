extends Control

## Headless smoke test: build the map and walk the full node chain.
## Run: godot --headless --path . res://tools/test_map.tscn

const MapScreen = preload("res://screens/map.gd")


func _ready() -> void:
	Game.new_game()
	var m := MapScreen.new()
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	print("MAP_NODES=", m.node_buttons.size())
	print("MAP_POSITIONS=", MapScreen.NODE_POS.size())
	print("MAP_CURRENT=", Game.current_node_id)

	var order: Array[String] = []
	for n in Data.NODES:
		order.append(String(n.id))
	for id in order:
		if id == "akhir":
			break
		if not Game.is_cleared(id):
			Game.mark_cleared(id)
	print("AFTER_CLEAR=", Game.current_node_id)
	print("CLEARED_COUNT=", Game.cleared.size())

	# Smoke-test a boss battle with the new lava boss and its sprite.
	var b := preload("res://screens/battle.gd").new()
	b.node_id = "api_boss"
	b.area_index = 0
	add_child(b)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	print("BATTLE_IS_BOSS=", b.is_boss, " ENEMIES=", b.enemies.size())
	b.queue_free()

	var ok := m.node_buttons.size() == 61 and Game.current_node_id == "akhir" and b.is_boss and b.enemies.size() == 1
	print("MAP_WORLD=", m.world.size)
	for n in Data.NODES:
		if not MapScreen.NODE_POS.has(String(n.id)):
			ok = false
			print("MISSING MAP POSITION: ", n.id)
	print("MAP_OK=", ok)
	get_tree().quit(0 if ok else 1)