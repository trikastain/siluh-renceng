extends Control

## Headless smoke test for the seven expansion areas: content, battles, camps and dialogue.
## Run: godot --headless --path . res://tools/test_expansion.tscn

const Data = preload("res://scripts/data.gd")
const MapScreen = preload("res://screens/map.gd")
const BattleScreen = preload("res://screens/battle.gd")
const CampScreen = preload("res://screens/camp.gd")
const DialogueScreen = preload("res://screens/dialogue.gd")

var failures: Array[String] = []
var checks := 0

func expect(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)

func _bg_for_area(index: int) -> Texture2D:
	var theme := String(Data.area(index).get("theme", "area1"))
	var path_name := "res://assets/art/bg_%s.png" % theme
	if ResourceLoader.exists(path_name):
		return load(path_name)
	return load("res://assets/art/bg_title.png")

func _ready() -> void:
	Game.new_game()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	await get_tree().process_frame

	var new_nodes := [
		"api_masuk", "api_cerita", "api_kamp", "api_boss",
		"bambu_masuk", "bambu_cerita", "bambu_kamp", "bambu_boss",
		"kota_masuk", "kota_cerita", "kota_kamp", "kota_boss",
		"roh_masuk", "roh_cerita", "roh_kamp", "roh_boss",
		"kristal_masuk", "kristal_cerita", "kristal_kamp", "kristal_boss",
		"hutan_masuk", "hutan_cerita", "hutan_kamp", "hutan_boss",
		"kuil_masuk", "kuil_cerita", "kuil_kamp", "kuil_boss",
	]
	for nid in new_nodes:
		var n: Dictionary = Data.node(nid)
		expect(not n.is_empty(), "missing node " + nid)
		if n.is_empty():
			continue
		expect(MapScreen.NODE_POS.has(nid), "missing map position for " + nid)
		expect(Data.NODE_ICONS.has(nid), "missing node icon for " + nid)
		var kind := String(n.get("kind", ""))
		expect(["story", "battle", "boss", "camp", "final"].has(kind), "bad kind for " + nid + ": " + kind)
		if kind in ["battle", "boss", "final"]:
			var enemies: Array = n.get("enemies", [])
			expect(enemies.size() > 0, "no enemies for " + nid)
			for eid in enemies:
				expect(Data.ENEMIES.has(String(eid)), "missing enemy " + String(eid) + " in " + nid)
		if kind == "story":
			expect(not String(n.get("dialogue", "")).is_empty(), "missing dialogue for " + nid)
		if kind == "camp":
			expect(not String(n.get("name", "")).is_empty(), "camp has no name: " + nid)

	# Smoke-test battles, camps and dialogue for a representative spread.
	var battle_nodes := ["api_masuk", "api_boss", "kuil_masuk", "kuil_boss", "hutan_masuk"]
	for nid in battle_nodes:
		var n: Dictionary = Data.node(nid)
		var b := BattleScreen.new()
		b.node_id = nid
		b.area_index = int(n.get("area", 0))
		b.is_final = String(n.get("kind", "")) == "final"
		root.add_child(b)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		expect(b.enemies.size() == n.get("enemies", []).size(), "enemy count mismatch for " + nid)
		expect(b.is_boss == (String(n.get("kind", "")) in ["boss", "final"]), "boss flag mismatch for " + nid)
		b.queue_free()
		await get_tree().process_frame

	for nid in ["api_kamp", "kuil_kamp"]:
		var n: Dictionary = Data.node(nid)
		var c := CampScreen.new()
		c.setup(nid, str(Data.area(int(n.get("area", 0))).get("name", "")))
		root.add_child(c)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		expect(c != null, "camp failed for " + nid)
		c.queue_free()
		await get_tree().process_frame

	for nid in ["api_cerita", "kuil_cerita", "hutan_cerita"]:
		var n: Dictionary = Data.node(nid)
		var d := DialogueScreen.new()
		d.setup(Data.dialogue(String(n.get("dialogue", ""))), _bg_for_area(int(n.get("area", 0))))
		root.add_child(d)
		await get_tree().process_frame
		await get_tree().process_frame
		expect(d != null, "dialogue failed for " + nid)
		d.queue_free()
		await get_tree().process_frame

	print("EXPANSION_CHECKS=", checks)
	print("EXPANSION_FAILURES=", failures.size())
	for f in failures:
		print("FAIL: ", f)
	print("EXPANSION_OK=", failures.is_empty())
	get_tree().quit(0 if failures.is_empty() else 1)