class_name HarvestableData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var max_durability: int = 100
@export var preferred_tool: ItemData.ToolCategory = ItemData.ToolCategory.NONE
@export var min_tool_tier: int = 0
@export var wrong_tool_multiplier: float = 0.25
@export var drop_item: ItemData = null
@export var drop_item_path: String = ""
@export var drop_min: int = 2
@export var drop_max: int = 4
