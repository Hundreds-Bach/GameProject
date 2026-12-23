class_name PlayerChopState
extends State

const DEFAULT_SWING_COOLDOWN: float = 0.35
const MIN_ARC_DURATION: float = 0.16
const MAX_ARC_DURATION: float = 0.28

var _remaining_time: float = 0.0


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func enter(_msg: Dictionary = {}) -> void:
	var player: Player = _get_player()
	if player == null:
		return

	var selected_item: ItemData = InventoryManager.get_selected_item()
	var cooldown: float = DEFAULT_SWING_COOLDOWN
	if selected_item != null and selected_item.attack_cooldown > 0.0:
		cooldown = selected_item.attack_cooldown

	player.start_swing_cooldown(cooldown)
	_remaining_time = clampf(cooldown * 0.55, MIN_ARC_DURATION, MAX_ARC_DURATION)

	var anim_prefix: String = "swing"
	if selected_item != null:
		if selected_item.tool_category == ItemData.ToolCategory.AXE:
			anim_prefix = "axe"
		elif selected_item.tool_category == ItemData.ToolCategory.PICKAXE:
			anim_prefix = "pickaxe"

	var speed_scale: float = clampf(DEFAULT_SWING_COOLDOWN / maxf(0.1, cooldown), 0.5, 1.5)
	player.play_directional_anim(anim_prefix, speed_scale)
	player.show_chop_arc()
	_apply_unified_swing(player, selected_item)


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


func _apply_unified_swing(player: Player, selected_item: ItemData) -> void:
	var facing: Vector2 = player.facing_direction
	if facing.length_squared() < 0.0001:
		facing = Vector2.DOWN
	else:
		facing = facing.normalized()

	var cos_threshold: float = cos(deg_to_rad(player.chop_cone_half_angle_deg))
	var max_range_sq: float = player.chop_range * player.chop_range

	var hit_effective_mob: bool = false
	var triggered_hard_hit: bool = false
	var recoil_direction: Vector2 = -facing

	# 1. Check combat targets in group "mob"
	var mobs: Array[Node] = get_tree().get_nodes_in_group("mob")
	for node: Node in mobs:
		if not (node is Node2D):
			continue
		var mob: Node2D = node as Node2D
		var dir_to_mob: Vector2 = mob.global_position - player.global_position
		var dist_sq: float = dir_to_mob.length_squared()
		if dist_sq > max_range_sq:
			continue
		var knockback_dir: Vector2 = facing
		if dist_sq >= 0.0001:
			var normalized_dir: Vector2 = dir_to_mob.normalized()
			if facing.dot(normalized_dir) < cos_threshold:
				continue
			knockback_dir = normalized_dir
		if mob.has_method("apply_combat_hit"):
			var mob_result: Variant = mob.call("apply_combat_hit", selected_item, knockback_dir)
			if mob_result is Dictionary:
				var eff: int = int((mob_result as Dictionary).get("effectiveness", HarvestableObject.HitEffectiveness.EFFECTIVE))
				if eff == HarvestableObject.HitEffectiveness.EFFECTIVE:
					hit_effective_mob = true
				else:
					triggered_hard_hit = true
					recoil_direction = -knockback_dir
			else:
				hit_effective_mob = true

	# 2. Check harvestable targets in group "harvestable"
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

	# Only apply hard-hit recoil if no EFFECTIVE mob was hit in this swing
	if triggered_hard_hit and not hit_effective_mob:
		player.apply_recoil(recoil_direction, 95.0)
		player.trigger_camera_shake(1.5, 0.1)
