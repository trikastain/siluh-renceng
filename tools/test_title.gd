extends Control

## Headless smoke test for the title screen main menu and settings overlay.
## Run: godot --headless --path . res://tools/test_title.tscn

const TitleScreen = preload("res://screens/title.gd")

func _ready() -> void:
	var t := TitleScreen.new()
	add_child(t)
	await get_tree().process_frame
	await get_tree().process_frame

	var texts: Array[String] = []
	for c in t.find_children("*", "Button", true, false):
		texts.append(String(c.text))
	print("TITLE_BUTTONS=", texts)
	var ok := texts.has("MULAI") and texts.has("LANJUT") and texts.has("PENGATURAN")

	# Open settings and confirm the dim layer appears.
	var settings_btn: Button = null
	for c in t.find_children("*", "Button", true, false):
		if String(c.text) == "PENGATURAN":
			settings_btn = c
			break
	if settings_btn != null:
		settings_btn.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		var dim_visible := false
		for c in t.find_children("*", "ColorRect", true, false):
			if c.visible and c.color.a > 0.5:
				dim_visible = true
				break
		print("TITLE_SETTINGS_DIM=", dim_visible)
		ok = ok and dim_visible
		# Close settings again.
		for c in t.find_children("*", "Button", true, false):
			if String(c.text) == "TUTUP":
				c.pressed.emit()
				break
		await get_tree().process_frame
		await get_tree().process_frame

	print("TITLE_OK=", ok)
	get_tree().quit(0 if ok else 1)