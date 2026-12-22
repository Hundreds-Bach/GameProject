class_name PlacedBlock
extends HarvestableObject

var _place_tween: Tween = null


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
