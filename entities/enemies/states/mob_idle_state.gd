class_name MobIdleState
extends State

@export var min_duration: float = 1.5
@export var max_duration: float = 3.5

var _remaining_time: float = 2.0


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	_remaining_time = randf_range(min_duration, maxf(min_duration, max_duration))


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.velocity = mob.velocity.move_toward(Vector2.ZERO, MobBase.DEFAULT_FRICTION * delta)
	mob.move_and_slide()

	_remaining_time -= delta
	if _remaining_time <= 0.0:
		transitioned.emit(self, "wander")
