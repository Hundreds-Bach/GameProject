class_name MobChaseState
extends State


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	var mob: MobBase = _get_mob()
	if mob != null:
		mob.set_aggro_visual(true)
		mob.play_mob_anim("walk")


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	var target: Player = mob.get_target_player()
	if target == null or not is_instance_valid(target):
		transitioned.emit(self, "idle")
		return

	var to_target: Vector2 = target.global_position - mob.global_position
	var dist: float = to_target.length()

	if dist > mob.get_deaggro_radius():
		transitioned.emit(self, "idle")
		return

	if dist <= mob.get_attack_range() and mob.can_attack():
		transitioned.emit(self, "attack")
		return

	var move_dir: Vector2 = to_target.normalized() if dist > 0.001 else Vector2.ZERO
	mob.set_facing_direction(move_dir)
	var target_vel: Vector2 = move_dir * mob.get_chase_speed()
	mob.velocity = mob.velocity.move_toward(target_vel, MobBase.DEFAULT_ACCELERATION * 1.4 * delta)
	mob.move_and_slide()
