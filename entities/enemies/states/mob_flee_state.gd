class_name MobFleeState
extends State

@export var flee_duration: float = 3.0

var _remaining_time: float = 0.0
var _flee_dir: Vector2 = Vector2.DOWN


func _get_mob() -> MobBase:
	if owner is MobBase:
		return owner as MobBase
	return null


func enter(_msg: Dictionary = {}) -> void:
	_remaining_time = flee_duration
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.play_mob_anim("walk")

	_flee_dir = mob.last_knockback_dir
	if _flee_dir.length_squared() < 0.0001:
		var angle: float = randf() * TAU
		_flee_dir = Vector2(cos(angle), sin(angle)).normalized()
	else:
		_flee_dir = _flee_dir.normalized()


func physics_update(delta: float) -> void:
	var mob: MobBase = _get_mob()
	if mob == null:
		return

	mob.set_facing_direction(_flee_dir)
	var target_vel: Vector2 = _flee_dir * mob.get_flee_speed()
	mob.velocity = mob.velocity.move_toward(target_vel, MobBase.DEFAULT_ACCELERATION * 1.3 * delta)
	mob.move_and_slide()

	if mob.get_slide_collision_count() > 0:
		var collision: KinematicCollision2D = mob.get_slide_collision(0)
		if collision != null:
			var normal: Vector2 = collision.get_normal()
			var steered: Vector2 = (_flee_dir + normal * 1.2).rotated(randf_range(-0.35, 0.35))
			if steered.length_squared() >= 0.0001:
				_flee_dir = steered.normalized()

	_remaining_time -= delta
	if _remaining_time <= 0.0:
		transitioned.emit(self, "idle")
