class_name PlacementSystem
extends Node2D

const PLACEMENT_COLLISION_MASK: int = 1 | 2 | 4 # World_Solid | Player | Enemy
const PLAYER_COLLISION_MASK: int = 2 # Layer 2: Player
const INTERACTABLE_COLLISION_MASK: int = 8 # Layer 4: Interactable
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
var _columns: Dictionary = {} # Vector2i -> BlockColumn
var _is_preview_active: bool = false
var _snapped_tile: Vector2i = Vector2i.ZERO
var _snapped_pos: Vector2 = Vector2.ZERO
var _preview_height: int = 0
var _preview_step_px: float = 8.0
var _can_place: bool = false
var _query_shape: RectangleShape2D = RectangleShape2D.new()
var _hovered_functional_block: FunctionalBlock = null
var _active_station: Node2D = null
var _height_label: Label = null


func _ready() -> void:
	z_index = 5
	_query_shape.size = Vector2(12.0, 10.0)

	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as Player
	if not ysort_container_path.is_empty():
		_ysort_container = get_node_or_null(ysort_container_path) as Node2D

	_setup_height_label()

	EventBus.crafting_table_opened.connect(_on_crafting_table_opened)
	EventBus.crafting_table_closed.connect(_on_crafting_table_closed)


func _process(_delta: float) -> void:
	_check_active_station_range()

	if _player == null or InventoryManager.is_any_ui_open():
		_set_hovered_functional_block(null)
		_clear_preview()
		return

	var mouse_world_pos: Vector2 = get_global_mouse_position()
	var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)
	var functional_target: FunctionalBlock = null
	if not shift_held and get_viewport().gui_get_hovered_control() == null:
		functional_target = _find_functional_block_at(mouse_world_pos)
		if functional_target != null and not _is_within_reach(functional_target.get_interaction_center()):
			functional_target = null

	_set_hovered_functional_block(functional_target)

	var placeable_item: ItemData = _get_active_placeable_item()
	var should_show_preview: bool = placeable_item != null and functional_target == null

	if not should_show_preview:
		_clear_preview()
		return

	_is_preview_active = true
	_snapped_tile = get_tile_coord(mouse_world_pos)
	_snapped_pos = tile_coord_to_world_pos(_snapped_tile)

	var existing_column: BlockColumn = _get_valid_column(_snapped_tile)
	if existing_column != null:
		_preview_height = existing_column.get_height()
		_preview_step_px = existing_column.get_stack_visual_step_px()
	else:
		_preview_height = 0
		_preview_step_px = 8.0

	_can_place = can_place_at(_snapped_tile, _snapped_pos, placeable_item)
	_update_height_label()
	queue_redraw()


func _draw() -> void:
	if not _is_preview_active or _player == null:
		return

	var effective_reach: float = _get_reach_radius()
	var local_player_pos: Vector2 = to_local(_player.global_position)
	draw_arc(local_player_pos, effective_reach, 0.0, TAU, 48, REACH_CIRCLE_COLOR, 1.0)

	var local_snapped: Vector2 = to_local(_snapped_pos)
	var lift_levels: int = mini(_preview_height, BlockColumn.MAX_HEIGHT - 1) if _preview_height >= BlockColumn.MAX_HEIGHT else _preview_height
	var vertical_lift: float = float(lift_levels) * _preview_step_px
	var half_tile: float = float(tile_size) * 0.5
	var tile_rect: Rect2 = Rect2(
		local_snapped.x - half_tile,
		local_snapped.y - float(tile_size) - vertical_lift,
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

	if InventoryManager.is_any_ui_open():
		return

	if get_viewport().gui_get_hovered_control() != null:
		return

	if _player == null:
		return

	var mouse_world_pos: Vector2 = get_global_mouse_position()

	# Priority 1: Interact with FunctionalBlock under cursor within reach (unless Shift is held)
	if not Input.is_key_pressed(KEY_SHIFT):
		var functional_block: FunctionalBlock = _find_functional_block_at(mouse_world_pos)
		if functional_block != null and _is_within_reach(functional_block.get_interaction_center()):
			functional_block.interact(_player)
			get_viewport().set_input_as_handled()
			return

	# Priority 2: Place held placeable block (ground or stacked up to MAX_HEIGHT = 3)
	var item: ItemData = _get_active_placeable_item()
	if item == null or _ysort_container == null:
		return

	var target_tile: Vector2i = get_tile_coord(mouse_world_pos)
	var target_pos: Vector2 = tile_coord_to_world_pos(target_tile)
	if not can_place_at(target_tile, target_pos, item):
		return

	var block_instance: Node = item.placeable_scene.instantiate()
	if not (block_instance is PlacedBlock):
		block_instance.queue_free()
		return

	var placed_block: PlacedBlock = block_instance as PlacedBlock
	var column: BlockColumn = _get_valid_column(target_tile)
	var created_new_column: bool = false

	if column == null:
		column = BlockColumn.new()
		column.tile_coord = target_tile
		column.position = _ysort_container.to_local(target_pos)
		column.column_emptied.connect(_on_column_emptied)
		_ysort_container.add_child(column)
		_columns[target_tile] = column
		created_new_column = true

	if not column.push_block(placed_block):
		placed_block.queue_free()
		if created_new_column:
			_columns.erase(target_tile)
			column.queue_free()
		return

	if not InventoryManager.consume_selected_hotbar_item(1):
		placed_block.queue_free()
		if created_new_column:
			_columns.erase(target_tile)
			column.queue_free()
		return

	get_viewport().set_input_as_handled()


func get_tile_coord(world_pos: Vector2) -> Vector2i:
	var ts: float = float(maxi(1, tile_size))
	return Vector2i(int(floorf(world_pos.x / ts)), int(floorf(world_pos.y / ts)))


func tile_coord_to_world_pos(tile_coord: Vector2i) -> Vector2:
	var ts: float = float(maxi(1, tile_size))
	return Vector2(float(tile_coord.x) * ts + ts * 0.5, float(tile_coord.y) * ts + ts)


func get_snapped_position(world_pos: Vector2) -> Vector2:
	return tile_coord_to_world_pos(get_tile_coord(world_pos))


func can_place_at(tile_coord: Vector2i, world_pos: Vector2, _item: ItemData = null) -> bool:
	if _player == null:
		return false

	var tile_center: Vector2 = Vector2(world_pos.x, world_pos.y - float(tile_size) * 0.5)
	if not _is_within_reach(tile_center):
		return false

	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null:
		return false

	var column: BlockColumn = _get_valid_column(tile_coord)
	if column != null:
		if not column.can_stack_more():
			return false
		# Only verify the Player is not overlapping the tile footprint
		return not _has_body_overlap(space_state, world_pos, PLAYER_COLLISION_MASK)

	return not _has_body_overlap(space_state, world_pos, PLACEMENT_COLLISION_MASK)


func _has_body_overlap(space_state: PhysicsDirectSpaceState2D, world_pos: Vector2, mask: int) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _query_shape
	query.transform = Transform2D(0.0, Vector2(world_pos.x, world_pos.y - 5.0))
	query.collision_mask = mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hits: Array[Dictionary] = space_state.intersect_shape(query, 1)
	return not hits.is_empty()


func _get_valid_column(tile_coord: Vector2i) -> BlockColumn:
	if not _columns.has(tile_coord):
		return null
	var candidate: Variant = _columns[tile_coord]
	if candidate is BlockColumn and is_instance_valid(candidate):
		var col: BlockColumn = candidate as BlockColumn
		if col.get_height() > 0:
			return col
	_columns.erase(tile_coord)
	return null


func _on_column_emptied(tile_coord: Vector2i, column: BlockColumn) -> void:
	if _columns.has(tile_coord) and _columns[tile_coord] == column:
		_columns.erase(tile_coord)


func _setup_height_label() -> void:
	_height_label = Label.new()
	_height_label.visible = false
	_height_label.focus_mode = Control.FOCUS_NONE
	_height_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_height_label.add_theme_font_size_override("font_size", 7)
	_height_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_height_label.add_theme_constant_override("outline_size", 2)
	add_child(_height_label)


func _update_height_label() -> void:
	if _height_label == null:
		return
	if not _is_preview_active or _preview_height <= 0:
		_height_label.visible = false
		return

	var display_level: int = mini(_preview_height + 1, BlockColumn.MAX_HEIGHT) if _can_place else _preview_height
	_height_label.text = "%d/%d" % [display_level, BlockColumn.MAX_HEIGHT]
	_height_label.add_theme_color_override("font_color", VALID_BORDER_COLOR if _can_place else INVALID_BORDER_COLOR)

	var local_snapped: Vector2 = to_local(_snapped_pos)
	var lift_levels: int = mini(_preview_height, BlockColumn.MAX_HEIGHT - 1) if _preview_height >= BlockColumn.MAX_HEIGHT else _preview_height
	var vertical_lift: float = float(lift_levels) * _preview_step_px
	_height_label.position = Vector2(
		roundf(local_snapped.x + float(tile_size) * 0.5 + 2.0),
		roundf(local_snapped.y - float(tile_size) - vertical_lift)
	)
	_height_label.visible = true


func _clear_preview() -> void:
	if _height_label != null:
		_height_label.visible = false
	if _is_preview_active:
		_is_preview_active = false
		queue_redraw()


func _find_functional_block_at(world_pos: Vector2) -> FunctionalBlock:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null:
		return null

	var point_query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	point_query.position = world_pos
	point_query.collision_mask = INTERACTABLE_COLLISION_MASK
	point_query.collide_with_areas = true
	point_query.collide_with_bodies = false

	var results: Array[Dictionary] = space_state.intersect_point(point_query, 8)
	for hit: Dictionary in results:
		var collider: Object = hit.get("collider", null)
		if collider is Area2D:
			var parent_node: Node = (collider as Area2D).get_parent()
			if parent_node is FunctionalBlock:
				return parent_node as FunctionalBlock
	return null


func _is_within_reach(target_point: Vector2) -> bool:
	if _player == null:
		return false
	return _player.global_position.distance_to(target_point) <= _get_reach_radius()


func _get_reach_radius() -> float:
	if _player != null:
		return _player.interaction_reach_radius
	return reach_radius


func _get_active_placeable_item() -> ItemData:
	var selected: ItemData = InventoryManager.get_selected_item()
	if selected == null or not selected.is_placeable or selected.placeable_scene == null:
		return null
	return selected


func _set_hovered_functional_block(block: FunctionalBlock) -> void:
	if _hovered_functional_block == block:
		return
	if is_instance_valid(_hovered_functional_block):
		_hovered_functional_block.set_highlighted(false)
	_hovered_functional_block = block
	if is_instance_valid(_hovered_functional_block):
		_hovered_functional_block.set_highlighted(true)


func _check_active_station_range() -> void:
	if not InventoryManager.is_crafting_table_open:
		return
	if not is_instance_valid(_active_station):
		_active_station = null
		InventoryManager.close_crafting_table()
		return
	if _player == null:
		return
	var station_center: Vector2 = _active_station.global_position + Vector2(0.0, -8.0)
	if _active_station is FunctionalBlock:
		station_center = (_active_station as FunctionalBlock).get_interaction_center()
	if not _is_within_reach(station_center):
		InventoryManager.close_crafting_table()


func _on_crafting_table_opened(station: Node2D) -> void:
	_active_station = station
	_set_hovered_functional_block(null)


func _on_crafting_table_closed() -> void:
	_active_station = null
