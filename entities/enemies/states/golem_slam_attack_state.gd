class_name GolemSlamAttackState
extends State

enum Phase {
	WINDUP,
	RECOVERY,
}

const SLAM_RADIUS: float = 34.0
const SLAM_FORWARD_OFFSET: float = 12.0
const RECOVERY_DURATION: float = 0.4
const RECOVERY_IMPACT_HOLD: float = 0.18
const BODY_RAISE_PX: float = 5.0

var _phase: Phase = Phase.WINDUP
var _windup_duration: float = 0.7
var _timer: float = 0.0
var _slam_center: Vector2 = Vector2.ZERO
var _slam_dir: Vector2 = Vector2.DOWN
var _telegraph: GolemSlamTelegraph = null
var _uses_slam_sprite: bool = false


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	_phase = Phase.WINDUP
	_windup_duration = maxf(0.15, mob.get_attack_windup())
	_timer = _windup_duration
	mob.velocity = Vector2.ZERO
	mob.set_aggro_visual(true)
	mob.set_telegraph_tint(true)

	var target: Player = mob.get_target_player()
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - mob.global_position
		if to_target.length_squared() >= 0.0001:
			_slam_dir = to_target.normalized()
		else:
			_slam_dir = mob.facing_direction
	else:
		_slam_dir = mob.facing_direction

	mob.set_facing_direction(_slam_dir)
	mob.set_sprite_facing_x(_slam_dir.x)
	_slam_center = mob.global_position + _slam_dir * SLAM_FORWARD_OFFSET

	_uses_slam_sprite = mob.set_mob_anim_frame("slam", 0)
	if not _uses_slam_sprite:
		_set_visuals_lift(mob, -BODY_RAISE_PX)
	_spawn_telegraph(mob)


func exit() -> void:
	_clear_telegraph()
	var mob: MobBase = _get_mob()
	if mob != null:
		mob.set_telegraph_tint(false)
		_set_visuals_lift(mob, 0.0)


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.velocity = mob.velocity.move_toward(Vector2.ZERO, MobBase.DEFAULT_FRICTION * delta)
	mob.move_and_slide()

	_timer -= delta
	if _phase == Phase.WINDUP:
		var progress: float = 1.0 - clampf(_timer / _windup_duration, 0.0, 1.0)
		if is_instance_valid(_telegraph):
			_telegraph.set_progress(progress)
		if _uses_slam_sprite:
			mob.set_mob_anim_frame("slam", 1 if progress >= 0.5 else 0)
		if _timer <= 0.0:
			_execute_slam(mob)
			_phase = Phase.RECOVERY
			_timer = RECOVERY_DURATION
	elif _phase == Phase.RECOVERY:
		if _uses_slam_sprite and _timer <= RECOVERY_DURATION - RECOVERY_IMPACT_HOLD:
			mob.set_mob_anim_frame("slam", 3)
		if _timer <= 0.0:
			transitioned.emit(self, "chase")


func _execute_slam(mob: MobBase) -> void:
	if mob.is_dying_or_dead():
		_clear_telegraph()
		return

	_clear_telegraph()
	mob.set_telegraph_tint(false)
	_set_visuals_lift(mob, 0.0)
	if _uses_slam_sprite:
		mob.set_mob_anim_frame("slam", 2)
	mob.start_attack_cooldown()

	_spawn_slam_particles(mob)

	var target: Player = mob.get_target_player()
	if target == null or not is_instance_valid(target):
		return

	target.trigger_camera_shake(3.0, 0.18)

	var dist: float = target.global_position.distance_to(_slam_center)
	if dist <= SLAM_RADIUS:
		var knockback: Vector2 = (target.global_position - _slam_center).normalized()
		if knockback.length_squared() < 0.0001:
			knockback = _slam_dir
		target.take_damage(mob.get_attack_damage(), knockback * 1.35)


func _spawn_telegraph(mob: MobBase) -> void:
	_clear_telegraph()
	_telegraph = GolemSlamTelegraph.new()
	_telegraph.radius = SLAM_RADIUS
	mob.add_child(_telegraph)
	_telegraph.global_position = _slam_center
	_telegraph.set_progress(0.0)


func _clear_telegraph() -> void:
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func _set_visuals_lift(mob: MobBase, y_offset: float) -> void:
	var visuals: Node2D = mob.get_node_or_null("Visuals") as Node2D
	if visuals != null:
		visuals.position.y = y_offset


func _spawn_slam_particles(mob: MobBase) -> void:
	var parent_node: Node = mob.get_parent()
	if parent_node == null:
		return

	var dust: HitSparks = HitSparks.new()
	dust.configure(Color(0.68, 0.66, 0.60, 1.0), 16)
	dust.position = parent_node.to_local(_slam_center) if parent_node is Node2D else _slam_center
	parent_node.call_deferred("add_child", dust)
