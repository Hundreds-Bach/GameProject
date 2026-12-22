class_name Player
extends CharacterBody2D

const DEFAULT_MOVE_SPEED: float = 90.0
const DEFAULT_ACCELERATION: float = 650.0
const DEFAULT_FRICTION: float = 750.0

@export var stats: EntityStats = null

var facing_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func get_input_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func get_move_speed() -> float:
	if stats != null:
		return stats.move_speed
	return DEFAULT_MOVE_SPEED


func get_acceleration() -> float:
	if stats != null:
		return stats.acceleration
	return DEFAULT_ACCELERATION


func get_friction() -> float:
	if stats != null:
		return stats.friction
	return DEFAULT_FRICTION
