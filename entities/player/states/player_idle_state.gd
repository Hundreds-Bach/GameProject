class_name PlayerIdleState
extends State


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func physics_update(delta: float) -> void:
	var player: Player = _get_player()
	if player == null:
		return

	var input_dir: Vector2 = player.get_input_direction()
	if input_dir != Vector2.ZERO:
		transitioned.emit(self, "move")
		return

	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.get_friction() * delta)
	player.move_and_slide()
