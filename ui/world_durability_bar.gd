class_name WorldDurabilityBar
extends Node2D

const COLOR_NORMAL: Color = Color(0.956863, 0.815686, 0.247059, 1.0) # #F4D03F
const COLOR_LOW: Color = Color(0.901961, 0.494118, 0.133333, 1.0) # #E67E22
const COLOR_MUTED: Color = Color(0.690196, 0.745098, 0.772549, 1.0) # #B0BEC5
const LOW_RATIO_THRESHOLD: float = 0.25
const MUTED_FLASH_DURATION: float = 0.2

@export var normal_color: Color = COLOR_NORMAL
@export var low_color: Color = COLOR_LOW
@export var hide_delay: float = 2.0
@export var fade_out_duration: float = 0.25

var _fill_tween: Tween = null
var _color_tween: Tween = null
var _hide_tween: Tween = null
var _current_ratio: float = 1.0

@onready var _fill_pivot: Node2D = $FillPivot
@onready var _fill: Polygon2D = $FillPivot/Fill


func _ready() -> void:
	visible = false
	modulate.a = 1.0
	z_index = 10
	_fill_pivot.scale = Vector2(1.0, 1.0)
	_fill.color = normal_color


func set_durability(current: int, max_value: int, flash_muted: bool = false) -> void:
	if max_value <= 0:
		_hide_immediately()
		return

	var clamped: int = clampi(current, 0, max_value)
	_current_ratio = clampf(float(clamped) / float(max_value), 0.0, 1.0)

	if clamped <= 0 or clamped >= max_value:
		_hide_immediately()
		_fill_pivot.scale.y = _current_ratio
		return

	visible = true
	modulate.a = 1.0

	var base_color: Color = _get_ratio_color(_current_ratio)
	if not is_inside_tree():
		_fill_pivot.scale.y = _current_ratio
		_fill.color = base_color
		return

	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()

	_fill_tween = create_tween()
	_fill_tween.tween_property(_fill_pivot, "scale:y", _current_ratio, 0.1)

	if flash_muted:
		_play_muted_flash(base_color)
	else:
		if _color_tween != null and _color_tween.is_valid():
			_color_tween.kill()
		_fill.color = base_color

	_restart_hide_timer()


func flash_rejected() -> void:
	if _current_ratio <= 0.0 or _current_ratio >= 1.0:
		return

	visible = true
	modulate.a = 1.0

	if not is_inside_tree():
		return

	_play_muted_flash(_get_ratio_color(_current_ratio))
	_restart_hide_timer()


func _hide_immediately() -> void:
	if _hide_tween != null and _hide_tween.is_valid():
		_hide_tween.kill()
	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()
	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()
	visible = false
	modulate.a = 1.0


func _restart_hide_timer() -> void:
	if not is_inside_tree():
		return

	if _hide_tween != null and _hide_tween.is_valid():
		_hide_tween.kill()

	visible = true
	modulate.a = 1.0

	_hide_tween = create_tween()
	_hide_tween.tween_interval(maxf(0.0, hide_delay))
	_hide_tween.tween_property(self, "modulate:a", 0.0, maxf(0.01, fade_out_duration))
	_hide_tween.tween_callback(func() -> void: visible = false)


func _get_ratio_color(ratio: float) -> Color:
	if ratio < LOW_RATIO_THRESHOLD:
		return low_color
	return normal_color


func _play_muted_flash(revert_color: Color) -> void:
	if not is_inside_tree():
		_fill.color = revert_color
		return

	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()

	_fill.color = COLOR_MUTED
	_color_tween = create_tween()
	_color_tween.tween_interval(MUTED_FLASH_DURATION)
	_color_tween.tween_callback(func() -> void: _fill.color = revert_color)
