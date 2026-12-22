class_name ItemData
extends Resource

enum ItemType {
	MATERIAL,
	TOOL,
	WEAPON,
	CONSUMABLE,
	PLACEABLE,
}

enum ToolCategory {
	NONE,
	AXE,
	PICKAXE,
	SWORD,
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D = null
@export var item_type: ItemType = ItemType.MATERIAL
@export var tool_category: ToolCategory = ToolCategory.NONE
@export var tool_tier: int = 0
@export var max_stack: int = 64
@export var damage: int = 0
@export var attack_cooldown: float = 0.35
@export var combat_damage_flesh: int = 5
@export var combat_damage_stone: int = 1
@export var tool_power: int = 0
@export var wrong_tool_power: int = 0
@export var is_placeable: bool = false
@export var placeable_scene: PackedScene = null
