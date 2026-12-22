class_name WorldDurabilityBar
extends Node2D

var _fill_tween: Tween = null

@onready var _fill_pivot: Node2D = $FillPivot


func _ready() -> void:
	visible = false
	z_index = 10
	_fill_pivot.scale = Vector2(1.0, 1.0)


func set_durability(current: int, max_value: int) -> void:
	if max_value <= 0:
		visible = false
		return

	var clamped: int = clampi(current, 0, max_value)
	if clamped <= 0 or clamped >= max_value:
		if _fill_tween != null and _fill_tween.is_valid():
			_fill_tween.kill()
		visible = false
		return

	var ratio: float = clampf(float(clamped) / float(max_value), 0.0, 1.0)
	var was_hidden: bool = not visible
	visible = true

	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()

	if was_hidden:
		_fill_pivot.scale.y = 1.0

	_fill_tween = create_tween()
	_fill_tween.tween_property(_fill_pivot, "scale:y", ratio, 0.1)
