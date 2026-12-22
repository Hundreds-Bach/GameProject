class_name DamagePopup
extends Node2D

const RISE_DISTANCE: float = 16.0
const LIFETIME: float = 0.5

var _text: String = "0"
var _color: Color = Color.WHITE


func setup(amount: int, text_color: Color) -> void:
	_text = str(amount)
	_color = text_color


func _ready() -> void:
	z_index = 25

	var label: Label = Label.new()
	label.text = _text
	label.focus_mode = Control.FOCUS_NONE
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-16.0, -8.0)
	label.custom_minimum_size = Vector2(32.0, 14.0)
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", _color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - RISE_DISTANCE, LIFETIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
