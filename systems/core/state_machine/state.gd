class_name State
extends Node

@warning_ignore("unused_signal")
signal transitioned(source_state: State, new_state_name: String)


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass
