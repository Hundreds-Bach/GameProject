class_name FunctionalBlock
extends PlacedBlock

const HIGHLIGHT_MODULATE: Color = Color(1.22, 1.20, 1.08, 1.0)

var _is_highlighted: bool = false


func _init() -> void:
	allow_stacking_on_top = false


func _ready() -> void:
	allow_stacking_on_top = false
	super._ready()
	add_to_group("functional_block")


func interact(_player: Node) -> void:
	pass


func get_interaction_center() -> Vector2:
	return global_position + Vector2(0.0, -8.0 - float(stack_level) * stack_visual_step_px)


func set_highlighted(enabled: bool) -> void:
	if _is_highlighted == enabled:
		return
	_is_highlighted = enabled
	if _visuals != null and (_hit_tween == null or not _hit_tween.is_valid()):
		_visuals.modulate = HIGHLIGHT_MODULATE if _is_highlighted else Color.WHITE
