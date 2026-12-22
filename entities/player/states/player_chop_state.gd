class_name PlayerChopState
extends State

@export var chop_duration: float = 0.25

var _remaining_time: float = 0.0


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func enter(_msg: Dictionary = {}) -> void:
	_remaining_time = chop_duration
	var player: Player = _get_player()
	if player == null:
		return

	player.show_chop_arc()
	_apply_directional_chop(player)


func exit() -> void:
	var player: Player = _get_player()
	if player != null:
		player.hide_chop_arc()


func physics_update(delta: float) -> void:
	var player: Player = _get_player()
	if player == null:
		return

	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.get_friction() * delta)
	player.move_and_slide()

	_remaining_time -= delta
	if _remaining_time <= 0.0:
		if player.get_input_direction() != Vector2.ZERO:
			transitioned.emit(self, "move")
		else:
			transitioned.emit(self, "idle")


func _apply_directional_chop(player: Player) -> void:
	var facing: Vector2 = player.facing_direction
	if facing.length_squared() < 0.0001:
		facing = Vector2.DOWN
	else:
		facing = facing.normalized()

	var cos_threshold: float = cos(deg_to_rad(player.chop_cone_half_angle_deg))
	var max_range_sq: float = player.chop_range * player.chop_range
	var selected_item: ItemData = InventoryManager.get_selected_item()

	var triggered_hard_hit: bool = false
	var recoil_direction: Vector2 = -facing

	var harvestables: Array[Node] = get_tree().get_nodes_in_group("harvestable")
	for node: Node in harvestables:
		if not (node is Node2D):
			continue
		var target: Node2D = node as Node2D
		var dir_to_target: Vector2 = target.global_position - player.global_position
		var dist_sq: float = dir_to_target.length_squared()
		if dist_sq > max_range_sq:
			continue
		if dist_sq >= 0.0001:
			var dot_value: float = facing.dot(dir_to_target.normalized())
			if dot_value < cos_threshold:
				continue
		if target is HarvestableObject:
			var result: Dictionary = (target as HarvestableObject).apply_harvest_hit(selected_item)
			var effectiveness: int = int(result.get("effectiveness", HarvestableObject.HitEffectiveness.EFFECTIVE))
			if effectiveness != HarvestableObject.HitEffectiveness.EFFECTIVE:
				triggered_hard_hit = true
				if dist_sq >= 0.0001:
					recoil_direction = -dir_to_target.normalized()

	if triggered_hard_hit:
		player.apply_recoil(recoil_direction, 95.0)
		player.trigger_camera_shake(1.5, 0.1)
