class_name ItemData
extends Resource

enum ItemType {
	MATERIAL,
	TOOL,
	WEAPON,
	CONSUMABLE,
	PLACEABLE,
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D = null
@export var item_type: ItemType = ItemType.MATERIAL
@export var max_stack: int = 64
@export var damage: int = 0
@export var tool_power: int = 0
