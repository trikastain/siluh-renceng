
# Feature 7: CRAFTING SYSTEM
# Add to scripts/data.gd

const CRAFTING_RECIPES := {
	"ramuan_besar": {"inputs": {"ramuan_kecil": 3}, "output": {"ramuan_besar": 1}},
	"elixir_qi": {"inputs": {"ramuan_kecil": 2, "kerang_qi": 1}, "output": {"elixir_qi": 1}},
	"bunga_keselamatan": {"inputs": {"bunga_bintang": 1, "ramuan_besar": 1}, "output": {"bunga_keselamatan": 1}},
	"ramuan_mahkota": {"inputs": {"ramuan_besar": 2, "elixir_abadi": 1}, "output": {"ramuan_mahkota": 1}},
	"batu_manikam": {"inputs": {"batu_manikam_shard": 5}, "output": {"batu_manikam": 1}},
	"air_kehidupan": {"inputs": {"air_mawar": 3, "bunga_nirwana": 1}, "output": {"air_kehidupan": 1}},
	"totem_pelindung": {"inputs": {"perisai_roh": 2, "minyak_api": 1}, "output": {"totem_pelindung": 1}},
}

# Add to autoload/game.gd

func can_craft(recipe_id: String) -> bool:
	var recipe = Data.CRAFTING_RECIPES.get(recipe_id, {})
	var inputs = recipe.get("inputs", {})
	for item_id, count in inputs:
		if item_count(item_id) < count:
			return false
	return true

func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe = Data.CRAFTING_RECIPES[recipe_id]
	var inputs = recipe.get("inputs", {})
	var output = recipe.get("output", {})
	for item_id, count in inputs:
		use_item(item_id)  # consumes count
	for item_id, count in output:
		add_item(item_id, count)
	save()
	return true

# Add crafting screen in camp UI
