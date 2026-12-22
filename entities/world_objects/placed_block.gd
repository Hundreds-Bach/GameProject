class_name PlacedBlock
extends HarvestableObject

@export var allow_stacking_on_top: bool = true
@export var stack_visual_step_px: float = 8.0

var stack_level: int = 0

var _place_tween: Tween = null


func _ready() -> void:
	super._ready()
	z_index = 0
	_apply_stack_level_layout()


func set_stack_level(level: int) -> void:
	stack_level = maxi(0, level)
	position = Vector2.ZERO
	z_index = 0
	if is_node_ready():
		_apply_stack_level_layout()


func play_place_pop() -> void:
	var visuals: Node2D = get_node_or_null("Visuals") as Node2D
	if visuals == null:
		return

	if _place_tween != null and _place_tween.is_valid():
		_place_tween.kill()

	visuals.scale = Vector2(0.7, 0.7)
	_place_tween = create_tween()
	_place_tween.tween_property(visuals, "scale", Vector2(1.06, 1.06), 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_place_tween.tween_property(visuals, "scale", Vector2.ONE, 0.06)


func _apply_stack_level_layout() -> void:
	var vertical_offset: Vector2 = Vector2(0.0, -float(stack_level) * stack_visual_step_px)
	_visuals_base_position = vertical_offset

	if _visuals != null:
		_visuals.position = vertical_offset
		var shadow: CanvasItem = _visuals.get_node_or_null("Shadow") as CanvasItem
		if shadow != null:
			shadow.visible = stack_level == 0

	if _durability_bar != null:
		_durability_bar.position = bar_offset + vertical_offset

	var click_area: Node2D = get_node_or_null("ClickArea") as Node2D
	if click_area != null:
		click_area.position = vertical_offset

	var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null:
		collision_shape.disabled = stack_level > 0


func _get_world_spawn_parent() -> Node:
	var parent_node: Node = get_parent()
	if parent_node is BlockColumn:
		return parent_node.get_parent()
	return parent_node


func _get_world_spawn_position() -> Vector2:
	var parent_node: Node = get_parent()
	if parent_node is BlockColumn:
		return (parent_node as Node2D).position
	return position


func _get_hit_fx_offset() -> Vector2:
	return Vector2(0.0, -float(stack_level) * stack_visual_step_px)
