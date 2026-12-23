class_name PlayerIdleState
extends State


func _get_player() -> Player:
	if owner is Player:
		return owner as Player
	return null


func enter(_msg: Dictionary = {}) -> void:
	var player: Player = _get_player()
	if player != null:
		player.play_directional_anim("idle")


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
	if input_dir != Vector2.ZERO:
		transitioned.emit(self, "move")
		return

	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.get_friction() * delta)
	player.move_and_slide()
