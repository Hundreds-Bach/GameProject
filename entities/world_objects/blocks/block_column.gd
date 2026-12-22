class_name BlockColumn
extends Node2D

signal column_emptied(tile_coord: Vector2i, column: BlockColumn)

const MAX_HEIGHT: int = 3

var tile_coord: Vector2i = Vector2i.ZERO
var _blocks: Array[PlacedBlock] = []


func _ready() -> void:
	y_sort_enabled = false


func get_height() -> int:
	_prune_invalid_blocks()
	return _blocks.size()


func get_top_block() -> PlacedBlock:
	_prune_invalid_blocks()
	if _blocks.is_empty():
		return null
	return _blocks[_blocks.size() - 1]


func get_stack_visual_step_px() -> float:
	var top: PlacedBlock = get_top_block()
	if top != null:
		return top.stack_visual_step_px
	return 8.0


func can_stack_more() -> bool:
	_prune_invalid_blocks()
	if _blocks.size() >= MAX_HEIGHT:
		return false
	if _blocks.is_empty():
		return true
	var top: PlacedBlock = _blocks[_blocks.size() - 1]
	return top.allow_stacking_on_top


func push_block(block: PlacedBlock) -> bool:
	if block == null or not can_stack_more():
		return false

	# Covered block below is no longer harvestable until exposed again (LIFO breaking)
	if not _blocks.is_empty():
		var covered: PlacedBlock = _blocks[_blocks.size() - 1]
		if is_instance_valid(covered) and covered.is_in_group("harvestable"):
			covered.remove_from_group("harvestable")

	var new_level: int = _blocks.size()
	block.position = Vector2.ZERO
	block.z_index = 0
	add_child(block)
	block.set_stack_level(new_level)
	if not block.is_in_group("harvestable"):
		block.add_to_group("harvestable")

	block.destroyed.connect(_on_block_destroyed)
	_blocks.append(block)
	block.play_place_pop()
	return true


func _on_block_destroyed(harvestable: HarvestableObject) -> void:
	var idx: int = _blocks.find(harvestable)
	if idx != -1:
		_blocks.remove_at(idx)

	_prune_invalid_blocks()

	if _blocks.is_empty():
		column_emptied.emit(tile_coord, self)
		queue_free()
		return

	var exposed_top: PlacedBlock = _blocks[_blocks.size() - 1]
	if is_instance_valid(exposed_top) and not exposed_top.is_in_group("harvestable"):
		exposed_top.add_to_group("harvestable")


func _prune_invalid_blocks() -> void:
	for i: int in range(_blocks.size() - 1, -1, -1):
		if not is_instance_valid(_blocks[i]):
			_blocks.remove_at(i)
