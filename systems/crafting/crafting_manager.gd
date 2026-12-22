extends Node

const RECIPES_DIR: String = "res://data/recipes/"
const RECIPE_PATHS: Array[String] = [
	"res://data/recipes/recipe_ancient_planks.tres",
	"res://data/recipes/recipe_wooden_stick.tres",
	"res://data/recipes/recipe_crafting_table.tres",
	"res://data/recipes/recipe_stone_axe.tres",
	"res://data/recipes/recipe_stone_pickaxe.tres",
	"res://data/recipes/recipe_stone_sword.tres",
]

var recipes: Array[RecipeData] = []


func _ready() -> void:
	_load_recipes()


func find_matching_recipe(grid_slots: Array[InventorySlot], grid_size: int) -> RecipeData:
	if grid_size < 1 or grid_slots.size() != grid_size * grid_size:
		return null

	var has_any_item: bool = false
	for slot: InventorySlot in grid_slots:
		if slot != null and not slot.is_empty():
			has_any_item = true
			break

	if not has_any_item:
		return null

	var trimmed: Dictionary = _extract_trimmed_grid(grid_slots, grid_size)
	var trimmed_width: int = int(trimmed["width"])
	var trimmed_height: int = int(trimmed["height"])
	var trimmed_ids: Array[String] = trimmed["ids"] as Array[String]
	var grid_counts: Dictionary = _build_slot_id_counts(grid_slots)

	for recipe: RecipeData in recipes:
		if recipe == null or recipe.output_item == null:
			continue
		if recipe.is_shaped:
			if _matches_shaped(recipe, trimmed_ids, trimmed_width, trimmed_height):
				return recipe
		else:
			if _matches_shapeless(recipe, grid_counts):
				return recipe

	return null


func consume_ingredients_once(grid_slots: Array[InventorySlot]) -> void:
	for slot: InventorySlot in grid_slots:
		if slot != null and not slot.is_empty():
			slot.quantity -= 1
			if slot.quantity <= 0:
				slot.clear()


func get_max_craftable_times(grid_slots: Array[InventorySlot], recipe: RecipeData) -> int:
	if recipe == null:
		return 0

	var min_quantity: int = -1
	for slot: InventorySlot in grid_slots:
		if slot != null and not slot.is_empty():
			if min_quantity == -1 or slot.quantity < min_quantity:
				min_quantity = slot.quantity

	return maxi(0, min_quantity)


func _load_recipes() -> void:
	recipes.clear()
	var loaded_paths: Dictionary = {}

	for path: String in RECIPE_PATHS:
		_try_register_recipe(path, loaded_paths)

	var dir: DirAccess = DirAccess.open(RECIPES_DIR)
	if dir == null:
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				_try_register_recipe(RECIPES_DIR + clean_name, loaded_paths)
		file_name = dir.get_next()
	dir.list_dir_end()


func _try_register_recipe(path: String, loaded_paths: Dictionary) -> void:
	if loaded_paths.has(path):
		return
	if not ResourceLoader.exists(path):
		return
	var res: Resource = load(path)
	if res is RecipeData:
		recipes.append(res as RecipeData)
		loaded_paths[path] = true


func _extract_trimmed_grid(grid_slots: Array[InventorySlot], grid_size: int) -> Dictionary:
	var min_row: int = grid_size
	var max_row: int = -1
	var min_col: int = grid_size
	var max_col: int = -1

	for row: int in range(grid_size):
		for col: int in range(grid_size):
			var slot: InventorySlot = grid_slots[row * grid_size + col]
			if slot != null and not slot.is_empty():
				min_row = mini(min_row, row)
				max_row = maxi(max_row, row)
				min_col = mini(min_col, col)
				max_col = maxi(max_col, col)

	var width: int = max_col - min_col + 1
	var height: int = max_row - min_row + 1
	var ids: Array[String] = []
	for row: int in range(min_row, max_row + 1):
		for col: int in range(min_col, max_col + 1):
			var slot: InventorySlot = grid_slots[row * grid_size + col]
			if slot != null and not slot.is_empty():
				ids.append(slot.item.id)
			else:
				ids.append("")

	return {
		"width": width,
		"height": height,
		"ids": ids,
	}


func _matches_shaped(recipe: RecipeData, trimmed_ids: Array[String], width: int, height: int) -> bool:
	if recipe.grid_width != width or recipe.grid_height != height:
		return false

	if _matches_shaped_orientation(recipe, trimmed_ids, width, height, false):
		return true

	if recipe.allow_horizontal_mirror and width > 1:
		return _matches_shaped_orientation(recipe, trimmed_ids, width, height, true)

	return false


func _matches_shaped_orientation(
	recipe: RecipeData,
	trimmed_ids: Array[String],
	width: int,
	height: int,
	mirrored: bool
) -> bool:
	for row: int in range(height):
		for col: int in range(width):
			var recipe_col: int = (width - 1 - col) if mirrored else col
			var expected_item: ItemData = recipe.get_shaped_ingredient(row, recipe_col)
			var expected_id: String = expected_item.id if expected_item != null else ""
			var actual_id: String = trimmed_ids[row * width + col]
			if actual_id != expected_id:
				return false
	return true


func _build_slot_id_counts(grid_slots: Array[InventorySlot]) -> Dictionary:
	var counts: Dictionary = {}
	for slot: InventorySlot in grid_slots:
		if slot != null and not slot.is_empty():
			var item_id: String = slot.item.id
			counts[item_id] = int(counts.get(item_id, 0)) + 1
	return counts


func _matches_shapeless(recipe: RecipeData, grid_counts: Dictionary) -> bool:
	var recipe_counts: Dictionary = {}
	for item: ItemData in recipe.ingredients:
		if item != null:
			recipe_counts[item.id] = int(recipe_counts.get(item.id, 0)) + 1

	if recipe_counts.is_empty() or recipe_counts.size() != grid_counts.size():
		return false

	for key: Variant in recipe_counts.keys():
		if not grid_counts.has(key) or int(grid_counts[key]) != int(recipe_counts[key]):
			return false

	return true
