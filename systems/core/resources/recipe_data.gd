class_name RecipeData
extends Resource

@export var recipe_id: String = ""
@export var output_item: ItemData = null
@export var output_amount: int = 1
@export var is_shaped: bool = true
@export var allow_horizontal_mirror: bool = true
@export_range(1, 3) var grid_width: int = 3
@export_range(1, 3) var grid_height: int = 3
@export var ingredients: Array[ItemData] = []


func get_shaped_ingredient(row: int, col: int) -> ItemData:
	if row < 0 or row >= grid_height or col < 0 or col >= grid_width:
		return null
	var index: int = row * grid_width + col
	if index >= ingredients.size():
		return null
	return ingredients[index]
