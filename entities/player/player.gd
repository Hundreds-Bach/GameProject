class_name Player
extends CharacterBody2D

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")
const DEFAULT_MOVE_SPEED: float = 90.0
const DEFAULT_ACCELERATION: float = 650.0
const DEFAULT_FRICTION: float = 750.0
const FACING_INDICATOR_OFFSET: float = 11.0
const FACING_INDICATOR_ORIGIN: Vector2 = Vector2(0.0, -10.0)

@export var stats: EntityStats = null
@export var pickup_radius: float = 42.0
@export var chop_range: float = 48.0
@export var chop_cone_half_angle_deg: float = 45.0

var facing_direction: Vector2 = Vector2.DOWN
var is_inventory_open: bool = false

@onready var _facing_indicator: Node2D = $Visuals/FacingIndicator
@onready var _chop_arc: Polygon2D = $Visuals/ChopArc
@onready var _pickup_area: Area2D = $PickupArea
@onready var _pickup_shape: CollisionShape2D = $PickupArea/CollisionShape2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_apply_pickup_radius()
	_update_facing_indicator()
	_chop_arc.visible = false
	EventBus.inventory_toggled.connect(_on_inventory_toggled)
	EventBus.item_drop_requested.connect(_on_item_drop_requested)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pickup") and not is_inventory_open:
		collect_nearby_items()
		get_viewport().set_input_as_handled()


func get_input_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func set_facing_direction(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_direction = dir.normalized()
	_update_facing_indicator()


func collect_nearby_items() -> void:
	var overlapping: Array[Area2D] = _pickup_area.get_overlapping_areas()
	for area: Area2D in overlapping:
		if area is ItemDrop:
			(area as ItemDrop).collect()


func show_chop_arc() -> void:
	_chop_arc.rotation = facing_direction.angle()
	_chop_arc.visible = true


func hide_chop_arc() -> void:
	_chop_arc.visible = false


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


func _apply_pickup_radius() -> void:
	if _pickup_shape.shape is CircleShape2D:
		var circle: CircleShape2D = _pickup_shape.shape as CircleShape2D
		circle.radius = maxf(1.0, pickup_radius)


func _update_facing_indicator() -> void:
	_facing_indicator.position = FACING_INDICATOR_ORIGIN + facing_direction * FACING_INDICATOR_OFFSET


func _on_inventory_toggled(is_open: bool) -> void:
	is_inventory_open = is_open


func _on_item_drop_requested(item_data: Resource, amount: int) -> void:
	if not (item_data is ItemData) or amount <= 0:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
	drop.item_data = item_data as ItemData
	drop.quantity = amount
	drop.position = position + facing_direction * 14.0
	parent_node.call_deferred("add_child", drop)
