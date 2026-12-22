class_name RecipeData
extends Resource

const GRID_SIZE: int = 3
const SLOT_COUNT: int = 9

@export var recipe_id: String = ""
@export var output_item: ItemData = null
@export var output_amount: int = 1
@export var is_shaped: bool = true
@export var ingredients_grid: Array[ItemData] = [
	null, null, null,
	null, null, null,
	null, null, null,
]


func get_slot(row: int, col: int) -> ItemData:
	if row < 0 or row >= GRID_SIZE or col < 0 or col >= GRID_SIZE:
		push_warning("RecipeData.get_slot: out-of-bounds (%d, %d) in recipe '%s'." % [row, col, recipe_id])
		return null
	var index: int = row * GRID_SIZE + col
	if index >= ingredients_grid.size():
		return null
	return ingredients_grid[index]
