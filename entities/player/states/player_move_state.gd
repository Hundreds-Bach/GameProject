class_name PlayerMoveState
extends State


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func enter(_msg: Dictionary = {}) -> void:
	var player: Player = _get_player()
	if player != null:
		player.play_directional_anim("walk")


func handle_input(event: InputEvent) -> void:
	var player: Player = _get_player()
	if player == null:
		return

	if event.is_action_pressed("attack") and not InventoryManager.is_any_ui_open() and player.can_swing():
		transitioned.emit(self, "chop")
		get_viewport().set_input_as_handled()


func physics_update(delta: float) -> void:
	var player: Player = _get_player()
	if player == null:
		return

	var input_dir: Vector2 = player.get_input_direction()
	if input_dir == Vector2.ZERO:
		transitioned.emit(self, "idle")
		return

	player.set_facing_direction(input_dir)
	player.play_directional_anim("walk")
	var target_velocity: Vector2 = input_dir * player.get_move_speed()
	player.velocity = player.velocity.move_toward(target_velocity, player.get_acceleration() * delta)
	player.move_and_slide()
