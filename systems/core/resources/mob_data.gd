class_name MobData
extends Resource

enum BodyMaterial {
	FLESH,
	STONE,
}

@export var id: String = ""
@export var display_name: String = ""
@export var body_material: BodyMaterial = BodyMaterial.FLESH
@export var is_hostile: bool = false
@export var max_health: int = 50
@export var move_speed: float = 35.0
@export var flee_speed: float = 65.0
@export var chase_speed: float = 65.0
@export var aggro_radius: float = 95.0
@export var deaggro_radius: float = 150.0
@export var attack_range: float = 22.0
@export var attack_damage: int = 12
@export var attack_windup: float = 0.25
@export var attack_cooldown: float = 1.0
@export var knockback_resistance: float = 0.0
@export var drop_item: ItemData = null
@export var drop_min: int = 1
@export var drop_max: int = 2
@export var bonus_drop_item: ItemData = null
@export var bonus_drop_min: int = 0
@export var bonus_drop_max: int = 0
