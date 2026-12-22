class_name StateMachine
extends Node

@export var initial_state: State = null

var current_state: State = null
var _states: Dictionary = {}


func _ready() -> void:
	for child: Node in get_children():
		if child is State:
			var state: State = child as State
			var state_key: String = state.name.to_lower()
			_states[state_key] = state
			state.transitioned.connect(_on_state_transitioned)

	if initial_state == null:
		push_warning("StateMachine '%s': initial_state is not assigned." % get_path())
		return

	current_state = initial_state
	current_state.enter()


func _process(delta: float) -> void:
	if current_state == null:
		return
	current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state == null:
		return
	current_state.physics_update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if current_state == null:
		return
	current_state.handle_input(event)


func transition_to(new_state_name: String, msg: Dictionary = {}) -> void:
	var target_key: String = new_state_name.to_lower()
	if not _states.has(target_key):
		push_warning("StateMachine '%s': target state '%s' does not exist." % [get_path(), new_state_name])
		return

	var next_state: State = _states[target_key] as State
	if next_state == null:
		push_warning("StateMachine '%s': target state '%s' is invalid." % [get_path(), new_state_name])
		return

	if current_state != null:
		current_state.exit()

	current_state = next_state
	current_state.enter(msg)


func _on_state_transitioned(source_state: State, new_state_name: String) -> void:
	if source_state != current_state:
		var source_name: String = source_state.name if source_state != null else "null"
		push_warning("StateMachine '%s': ignored transition from inactive state '%s' to '%s'." % [get_path(), source_name, new_state_name])
		return

	transition_to(new_state_name)
