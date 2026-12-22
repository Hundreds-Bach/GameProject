class_name PlacementSystem
extends Node2D

const PLACEMENT_COLLISION_MASK: int = 1 | 2 | 4 # World_Solid | Player | Enemy
const REACH_CIRCLE_COLOR: Color = Color(0.95, 0.92, 0.78, 0.26)
const VALID_FILL_COLOR: Color = Color(0.24, 0.88, 0.38, 0.32)
const VALID_BORDER_COLOR: Color = Color(0.36, 0.96, 0.50, 0.85)
const INVALID_FILL_COLOR: Color = Color(0.92, 0.24, 0.24, 0.32)
const INVALID_BORDER_COLOR: Color = Color(0.98, 0.36, 0.36, 0.85)

@export var tile_size: int = 16
@export var reach_radius: float = 64.0
@export var player_path: NodePath = NodePath("")
@export var ysort_container_path: NodePath = NodePath("")

var _player: Player = null
var _ysort_container: Node2D = null
var _is_inventory_open: bool = false
var _is_preview_active: bool = false
var _snapped_pos: Vector2 = Vector2.ZERO
var _can_place: bool = false
var _query_shape: RectangleShape2D = RectangleShape2D.new()


func _ready() -> void:
	z_index = 5
	_query_shape.size = Vector2(12.0, 10.0)

	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as Player
	if not ysort_container_path.is_empty():
		_ysort_container = get_node_or_null(ysort_container_path) as Node2D

	EventBus.inventory_toggled.connect(_on_inventory_toggled)


func _process(_delta: float) -> void:
	var placeable_item: ItemData = _get_active_placeable_item()
	var should_show: bool = placeable_item != null and _player != null and not _is_inventory_open

	if not should_show:
		if _is_preview_active:
			_is_preview_active = false
			queue_redraw()
		return

	_is_preview_active = true
	_snapped_pos = get_snapped_position(get_global_mouse_position())
	_can_place = can_place_at(_snapped_pos)
	queue_redraw()


func _draw() -> void:
	if not _is_preview_active or _player == null:
		return

	var effective_reach: float = _get_reach_radius()
	var local_player_pos: Vector2 = to_local(_player.global_position)
	draw_arc(local_player_pos, effective_reach, 0.0, TAU, 48, REACH_CIRCLE_COLOR, 1.0)

	var local_snapped: Vector2 = to_local(_snapped_pos)
	var half_tile: float = float(tile_size) * 0.5
	var tile_rect: Rect2 = Rect2(
		local_snapped.x - half_tile,
		local_snapped.y - float(tile_size),
		float(tile_size),
		float(tile_size)
	)
	var fill_color: Color = VALID_FILL_COLOR if _can_place else INVALID_FILL_COLOR
	var border_color: Color = VALID_BORDER_COLOR if _can_place else INVALID_BORDER_COLOR
	draw_rect(tile_rect, fill_color, true)
	draw_rect(tile_rect, border_color, false, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("place_block"):
		return

	if _is_inventory_open:
		return

	if get_viewport().gui_get_hovered_control() != null:
		return

	var item: ItemData = _get_active_placeable_item()
	if item == null or _player == null or _ysort_container == null:
		return

	var target_pos: Vector2 = get_snapped_position(get_global_mouse_position())
	if not can_place_at(target_pos):
		return

	if not InventoryManager.consume_selected_hotbar_item(1):
		return

	var block_instance: Node = item.placeable_scene.instantiate()
	if block_instance is Node2D:
		var block_node: Node2D = block_instance as Node2D
		block_node.position = _ysort_container.to_local(target_pos)
		_ysort_container.add_child(block_node)
		if block_node is PlacedBlock:
			(block_node as PlacedBlock).play_place_pop()

	get_viewport().set_input_as_handled()


func get_snapped_position(world_pos: Vector2) -> Vector2:
	var ts: float = float(maxi(1, tile_size))
	var cell_x: float = floorf(world_pos.x / ts)
	var cell_y: float = floorf(world_pos.y / ts)
	return Vector2(cell_x * ts + ts * 0.5, cell_y * ts + ts)


func can_place_at(world_pos: Vector2) -> bool:
	if _player == null:
		return false

	var effective_reach: float = _get_reach_radius()
	var tile_center: Vector2 = Vector2(world_pos.x, world_pos.y - float(tile_size) * 0.5)
	if _player.global_position.distance_to(tile_center) > effective_reach:
		return false

	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null:
		return false

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _query_shape
	query.transform = Transform2D(0.0, Vector2(world_pos.x, world_pos.y - 5.0))
	query.collision_mask = PLACEMENT_COLLISION_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var hits: Array[Dictionary] = space_state.intersect_shape(query, 1)
	return hits.is_empty()


func _get_reach_radius() -> float:
	if _player != null:
		return _player.interaction_reach_radius
	return reach_radius


func _get_active_placeable_item() -> ItemData:
	var selected: ItemData = InventoryManager.get_selected_item()
	if selected == null or not selected.is_placeable or selected.placeable_scene == null:
		return null
	return selected


func _on_inventory_toggled(is_open: bool) -> void:
	_is_inventory_open = is_open
	if is_open and _is_preview_active:
		_is_preview_active = false
		queue_redraw()
