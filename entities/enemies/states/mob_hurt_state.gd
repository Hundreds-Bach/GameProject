class_name MobHurtState
extends State

@export var hurt_duration: float = 0.18

var _remaining_time: float = 0.0


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(msg: Dictionary = {}) -> void:
	_remaining_time = hurt_duration
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	var knockback_dir: Vector2 = msg.get("knockback_dir", mob.last_knockback_dir) as Vector2
	if knockback_dir.length_squared() < 0.0001:
		knockback_dir = -mob.facing_direction
	var impulse: float = MobBase.DEFAULT_KNOCKBACK_IMPULSE * mob.get_knockback_scale()
	mob.velocity = knockback_dir.normalized() * impulse
	mob.play_mob_anim("hurt")


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.velocity = mob.velocity.move_toward(Vector2.ZERO, MobBase.DEFAULT_FRICTION * delta)
	mob.move_and_slide()

	_remaining_time -= delta
	if _remaining_time <= 0.0:
		var next_state: String = mob.get_post_hurt_state_name()
		transitioned.emit(self, next_state)
