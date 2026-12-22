class_name PlayerHurtState
extends State

@export var hurt_duration: float = 0.22
@export var knockback_speed: float = 140.0

var _remaining_time: float = 0.0


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func enter(msg: Dictionary = {}) -> void:
	_remaining_time = hurt_duration
	var player: Player = _get_player()
	if player == null:
		return

	var knockback_dir: Vector2 = msg.get("knockback_dir", -player.facing_direction) as Vector2
	if knockback_dir.length_squared() < 0.0001:
		knockback_dir = -player.facing_direction
	player.velocity = knockback_dir.normalized() * knockback_speed
	player.play_hurt_flash()
	player.trigger_camera_shake(2.0, 0.14)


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
