class_name MobWanderState
extends State

@export var min_duration: float = 1.0
@export var max_duration: float = 2.5

var _remaining_time: float = 1.5
var _wander_dir: Vector2 = Vector2.ZERO


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	_remaining_time = randf_range(min_duration, maxf(min_duration, max_duration))
	var angle: float = randf() * TAU
	_wander_dir = Vector2(cos(angle), sin(angle)).normalized()
	var mob: MobBase = _get_mob()
	if mob != null:
		mob.set_aggro_visual(false)
		mob.play_mob_anim("walk")


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	if mob.is_hostile():
		var target: Player = mob.get_target_player()
		if target != null and mob.global_position.distance_to(target.global_position) <= mob.get_aggro_radius():
			transitioned.emit(self, "chase")
			return

	mob.set_facing_direction(_wander_dir)
	var target_vel: Vector2 = _wander_dir * mob.get_move_speed()
	mob.velocity = mob.velocity.move_toward(target_vel, MobBase.DEFAULT_ACCELERATION * delta)
	mob.move_and_slide()

	if mob.get_slide_collision_count() > 0:
		var collision: KinematicCollision2D = mob.get_slide_collision(0)
		if collision != null:
			_wander_dir = _wander_dir.bounce(collision.get_normal()).normalized()

	_remaining_time -= delta
	if _remaining_time <= 0.0:
		transitioned.emit(self, "idle")
