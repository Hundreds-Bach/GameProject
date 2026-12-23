class_name MobAttackState
extends State

enum Phase {
	WINDUP,
	RECOVERY,
}

const RECOVERY_DURATION: float = 0.25
const LUNGE_SPEED: float = 115.0
const PULLBACK_SPEED: float = 28.0
const HIT_REACH_MARGIN: float = 8.0

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _attack_dir: Vector2 = Vector2.DOWN


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	_phase = Phase.WINDUP
	_timer = mob.get_attack_windup()
	mob.set_aggro_visual(true)
	mob.set_telegraph_tint(true)
	mob.play_mob_anim("attack")

	var target: Player = mob.get_target_player()
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - mob.global_position
		if to_target.length_squared() >= 0.0001:
			_attack_dir = to_target.normalized()
		else:
			_attack_dir = mob.facing_direction
	else:
		_attack_dir = mob.facing_direction

	mob.set_facing_direction(_attack_dir)
	mob.velocity = -_attack_dir * PULLBACK_SPEED


func exit() -> void:
	var mob: MobBase = _get_mob()
	if mob != null:
		mob.set_telegraph_tint(false)


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.velocity = mob.velocity.move_toward(Vector2.ZERO, MobBase.DEFAULT_FRICTION * delta)
	mob.move_and_slide()

	_timer -= delta
	if _phase == Phase.WINDUP and _timer <= 0.0:
		_execute_strike(mob)
		_phase = Phase.RECOVERY
		_timer = RECOVERY_DURATION
	elif _phase == Phase.RECOVERY and _timer <= 0.0:
		transitioned.emit(self, "chase")


func _execute_strike(mob: MobBase) -> void:
	mob.set_telegraph_tint(false)
	mob.start_attack_cooldown()
	mob.velocity = _attack_dir * LUNGE_SPEED

	var target: Player = mob.get_target_player()
	if target == null or not is_instance_valid(target):
		return

	var dist: float = mob.global_position.distance_to(target.global_position)
	if dist <= mob.get_attack_range() + HIT_REACH_MARGIN:
		var knockback: Vector2 = (target.global_position - mob.global_position).normalized()
		if knockback.length_squared() < 0.0001:
			knockback = _attack_dir
		target.take_damage(mob.get_attack_damage(), knockback)
