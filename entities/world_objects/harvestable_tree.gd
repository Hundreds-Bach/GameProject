class_name HarvestableTree
extends StaticBody2D

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")

@export var max_hp: int = 3
@export var drop_item: ItemData = preload("res://data/items/wood.tres")
@export var drop_min: int = 2
@export var drop_max: int = 4
@export var drop_scatter_radius: float = 16.0

var _current_hp: int = 0
var _is_destroyed: bool = false
var _hit_tween: Tween = null

@onready var _visuals: Node2D = $Visuals


func _ready() -> void:
	add_to_group("harvestable")
	_current_hp = maxi(1, max_hp)


func take_chop_damage(amount: int) -> void:
	if _is_destroyed or amount <= 0:
		return

	_current_hp -= amount
	_play_hit_feedback()

	if _current_hp <= 0:
		_is_destroyed = true
		_spawn_drops()
		queue_free()


func _play_hit_feedback() -> void:
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_visuals.position = Vector2.ZERO
	_visuals.modulate = Color(1.5, 1.5, 1.5, 1.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_visuals, "modulate", Color.WHITE, 0.14)
	_hit_tween.tween_property(_visuals, "position:x", 2.5, 0.04)
	_hit_tween.chain().tween_property(_visuals, "position:x", -2.5, 0.05)
	_hit_tween.chain().tween_property(_visuals, "position:x", 0.0, 0.04)


func _spawn_drops() -> void:
	if drop_item == null:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var low: int = mini(drop_min, drop_max)
	var high: int = maxi(drop_min, drop_max)
	var drop_count: int = randi_range(maxi(0, low), maxi(0, high))

	for _i: int in range(drop_count):
		var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
		drop.item_data = drop_item
		drop.quantity = 1
		var angle: float = randf() * TAU
		var distance: float = randf_range(6.0, maxf(6.0, drop_scatter_radius))
		var offset: Vector2 = Vector2(cos(angle) * distance, sin(angle) * distance * 0.7)
		drop.position = position + offset
		parent_node.call_deferred("add_child", drop)
