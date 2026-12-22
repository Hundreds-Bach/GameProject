class_name WorldDurabilityBar
extends Node2D

const COLOR_NORMAL: Color = Color(0.956863, 0.815686, 0.247059, 1.0) # #F4D03F
const COLOR_LOW: Color = Color(0.901961, 0.494118, 0.133333, 1.0) # #E67E22
const COLOR_MUTED: Color = Color(0.690196, 0.745098, 0.772549, 1.0) # #B0BEC5
const LOW_RATIO_THRESHOLD: float = 0.25
const MUTED_FLASH_DURATION: float = 0.2

var _fill_tween: Tween = null
var _color_tween: Tween = null
var _current_ratio: float = 1.0

@onready var _fill_pivot: Node2D = $FillPivot
@onready var _fill: Polygon2D = $FillPivot/Fill


func _ready() -> void:
	visible = false
	z_index = 10
	_fill_pivot.scale = Vector2(1.0, 1.0)
	_fill.color = COLOR_NORMAL


func set_durability(current: int, max_value: int, flash_muted: bool = false) -> void:
	if max_value <= 0:
		visible = false
		return

	var clamped: int = clampi(current, 0, max_value)
	if clamped <= 0 or clamped >= max_value:
		if _fill_tween != null and _fill_tween.is_valid():
			_fill_tween.kill()
		if _color_tween != null and _color_tween.is_valid():
			_color_tween.kill()
		visible = false
		return

	_current_ratio = clampf(float(clamped) / float(max_value), 0.0, 1.0)
	var was_hidden: bool = not visible
	visible = true

	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()

	if was_hidden:
		_fill_pivot.scale.y = 1.0

	_fill_tween = create_tween()
	_fill_tween.tween_property(_fill_pivot, "scale:y", _current_ratio, 0.1)

	var base_color: Color = _get_ratio_color(_current_ratio)
	if flash_muted:
		_play_muted_flash(base_color)
	else:
		if _color_tween != null and _color_tween.is_valid():
			_color_tween.kill()
		_fill.color = base_color


func flash_rejected() -> void:
	if not visible:
		return
	_play_muted_flash(_get_ratio_color(_current_ratio))


func _get_ratio_color(ratio: float) -> Color:
	if ratio < LOW_RATIO_THRESHOLD:
		return COLOR_LOW
	return COLOR_NORMAL


func _play_muted_flash(revert_color: Color) -> void:
	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()

	_fill.color = COLOR_MUTED
	_color_tween = create_tween()
	_color_tween.tween_interval(MUTED_FLASH_DURATION)
	_color_tween.tween_callback(func() -> void: _fill.color = revert_color)
