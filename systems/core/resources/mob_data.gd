class_name MobData
extends Resource

enum BodyMaterial {
	FLESH,
	STONE,
}

@export var id: String = ""
@export var display_name: String = ""
@export var body_material: BodyMaterial = BodyMaterial.FLESH
@export var max_health: int = 50
@export var move_speed: float = 35.0
@export var flee_speed: float = 65.0
@export var knockback_resistance: float = 0.0
@export var drop_item: ItemData = null
@export var drop_min: int = 1
@export var drop_max: int = 2
