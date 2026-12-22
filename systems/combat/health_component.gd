class_name HealthComponent
extends Node

signal health_changed(current: int, max_hp: int)
signal damaged(amount: int, knockback_dir: Vector2)
signal died()

@export var max_health: int = 100
@export var invulnerability_time: float = 0.4

var current_health: int = 100

var _invulnerable_timer: float = 0.0


func _ready() -> void:
	max_health = maxi(1, max_health)
	current_health = max_health
	health_changed.emit(current_health, max_health)


func _physics_process(delta: float) -> void:
	if _invulnerable_timer > 0.0:
		_invulnerable_timer = maxf(0.0, _invulnerable_timer - delta)


func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	if amount <= 0 or is_dead() or _invulnerable_timer > 0.0:
		return false

	current_health = maxi(0, current_health - amount)
	_invulnerable_timer = maxf(0.0, invulnerability_time)

	health_changed.emit(current_health, max_health)
	damaged.emit(amount, knockback_dir)

	if current_health <= 0:
		died.emit()

	return true


func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	var new_hp: int = mini(max_health, current_health + amount)
	if new_hp == current_health:
		return
	current_health = new_hp
	health_changed.emit(current_health, max_health)


func is_dead() -> bool:
	return current_health <= 0


func is_invulnerable() -> bool:
	return _invulnerable_timer > 0.0


func reset_health(respawn_invuln: float = 0.8) -> void:
	current_health = max_health
	_invulnerable_timer = maxf(0.0, respawn_invuln)
	health_changed.emit(current_health, max_health)
