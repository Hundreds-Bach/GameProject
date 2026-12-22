class_name GolemSlamTelegraph
extends Node2D

var radius: float = 34.0
var progress: float = 0.0


func _ready() -> void:
	top_level = true
	z_index = -5


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.16 + progress * 0.28
	draw_circle(Vector2.ZERO, radius, Color(0.92, 0.20, 0.16, pulse))
	draw_circle(Vector2.ZERO, radius * progress, Color(0.98, 0.34, 0.22, 0.22 + progress * 0.25))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.32, 0.24, 0.85), 1.5)
