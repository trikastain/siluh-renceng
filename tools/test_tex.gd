extends SceneTree
func _initialize():
	var t = load("res://assets/art/bg_title.png")
	var img = t.get_image()
	print("size=", img.get_size(), " fmt=", img.get_format())
	for p in [Vector2i(1390,290), Vector2i(800,500), Vector2i(300,700), Vector2i(100,100)]:
		print(p, " -> ", img.get_pixel(p.x, p.y))
	quit()
