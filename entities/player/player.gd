class_name Player
extends CharacterBody2D

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")
const DEFAULT_MOVE_SPEED: float = 90.0
const DEFAULT_ACCELERATION: float = 650.0
const DEFAULT_FRICTION: float = 750.0
const FACING_INDICATOR_OFFSET: float = 11.0
const FACING_INDICATOR_ORIGIN: Vector2 = Vector2(0.0, -10.0)

@export var stats: EntityStats = null
@export var pickup_radius: float = 42.0
@export var chop_range: float = 48.0
@export var chop_cone_half_angle_deg: float = 45.0
@export var interaction_reach_radius: float = 64.0

var facing_direction: Vector2 = Vector2.DOWN
var is_inventory_open: bool = false

var _swing_cooldown_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _shake_tween: Tween = null
var _hurt_flash_tween: Tween = null

@onready var _visuals: Node2D = $Visuals
@onready var _animated_sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var _chop_arc: Polygon2D = $Visuals/ChopArc
@onready var _pickup_area: Area2D = $PickupArea
@onready var _pickup_shape: CollisionShape2D = $PickupArea/CollisionShape2D
@onready var _camera: Camera2D = $Camera2D
@onready var _health_component: HealthComponent = $HealthComponent
@onready var _state_machine: StateMachine = $StateMachine


func _ready() -> void:
	add_to_group("player")
	_spawn_position = position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_apply_pickup_radius()
	_chop_arc.visible = false
	play_directional_anim("idle")
	if _health_component != null:
		if stats != null and stats.max_health > 0:
			_health_component.max_health = stats.max_health
			_health_component.current_health = stats.max_health
		_health_component.health_changed.connect(_on_health_changed)
		_health_component.damaged.connect(_on_damaged)
		_health_component.died.connect(_on_died)
		EventBus.player_health_changed.emit(_health_component.current_health, _health_component.max_health)
	EventBus.inventory_toggled.connect(_on_inventory_toggled)
	EventBus.item_drop_requested.connect(_on_item_drop_requested)


func _physics_process(delta: float) -> void:
	if _swing_cooldown_timer > 0.0:
		_swing_cooldown_timer = maxf(0.0, _swing_cooldown_timer - delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pickup") and not InventoryManager.is_any_ui_open():
		collect_nearby_items()
		get_viewport().set_input_as_handled()


func get_input_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func set_facing_direction(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_direction = dir.normalized()


func play_directional_anim(prefix: String, speed_scale: float = 1.0) -> void:
	if _animated_sprite == null or _animated_sprite.sprite_frames == null:
		return

	var suffix: String = "down"
	if absf(facing_direction.x) >= absf(facing_direction.y):
		suffix = "side"
		_animated_sprite.flip_h = facing_direction.x < 0.0
	else:
		_animated_sprite.flip_h = false
		suffix = "up" if facing_direction.y < 0.0 else "down"

	var anim_name: StringName = StringName("%s_%s" % [prefix, suffix])
	if not _animated_sprite.sprite_frames.has_animation(anim_name):
		var fallback_name: StringName = StringName("swing_%s" % suffix)
		if prefix != "swing" and _animated_sprite.sprite_frames.has_animation(fallback_name):
			anim_name = fallback_name
		else:
			return

	_animated_sprite.speed_scale = maxf(0.1, speed_scale)
	if _animated_sprite.animation != anim_name or not _animated_sprite.is_playing():
		_animated_sprite.play(anim_name)


func collect_nearby_items() -> void:
	var overlapping: Array[Area2D] = _pickup_area.get_overlapping_areas()
	for area: Area2D in overlapping:
		if area is ItemDrop:
			(area as ItemDrop).collect()


func show_chop_arc() -> void:
	_chop_arc.rotation = facing_direction.angle()
	_chop_arc.visible = true


func hide_chop_arc() -> void:
	_chop_arc.visible = false


func can_swing() -> bool:
	return _swing_cooldown_timer <= 0.0


func start_swing_cooldown(duration: float) -> void:
	_swing_cooldown_timer = maxf(0.05, duration)


func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	if _health_component == null:
		return false
	return _health_component.take_damage(amount, knockback_dir)


func play_hurt_flash() -> void:
	var flash_target: CanvasItem = _animated_sprite if _animated_sprite != null else _visuals
	if flash_target == null:
		return
	if _hurt_flash_tween != null and _hurt_flash_tween.is_valid():
		_hurt_flash_tween.kill()
	flash_target.modulate = Color(1.6, 0.45, 0.45, 1.0)
	_hurt_flash_tween = create_tween()
	_hurt_flash_tween.tween_property(flash_target, "modulate", Color.WHITE, 0.18)


func apply_recoil(away_dir: Vector2, strength: float = 95.0) -> void:
	var push_dir: Vector2 = away_dir
	if push_dir.length_squared() < 0.0001:
		push_dir = -facing_direction
	if push_dir.length_squared() < 0.0001:
		push_dir = Vector2.UP
	velocity = push_dir.normalized() * strength


func trigger_camera_shake(intensity: float = 1.5, duration: float = 0.1) -> void:
	if _camera == null:
		return

	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()

	_camera.offset = Vector2.ZERO
	var step_count: int = 4
	var step_time: float = maxf(0.015, duration / float(step_count))

	_shake_tween = create_tween()
	for _i: int in range(step_count):
		var rand_offset: Vector2 = Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		_shake_tween.tween_property(_camera, "offset", rand_offset, step_time)
	_shake_tween.tween_callback(func() -> void: _camera.offset = Vector2.ZERO)


func get_move_speed() -> float:
	if stats != null:
		return stats.move_speed
	return DEFAULT_MOVE_SPEED


func get_acceleration() -> float:
	if stats != null:
		return stats.acceleration
	return DEFAULT_ACCELERATION


func get_friction() -> float:
	if stats != null:
		return stats.friction
	return DEFAULT_FRICTION


func _apply_pickup_radius() -> void:
	if _pickup_shape.shape is CircleShape2D:
		var circle: CircleShape2D = _pickup_shape.shape as CircleShape2D
		circle.radius = maxf(1.0, pickup_radius)


func _on_inventory_toggled(is_open: bool) -> void:
	is_inventory_open = is_open


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.player_health_changed.emit(current, max_hp)


func _on_damaged(amount: int, knockback_dir: Vector2) -> void:
	EventBus.entity_damaged.emit(self, amount, knockback_dir)
	if _health_component != null and not _health_component.is_dead() and _state_machine != null:
		_state_machine.transition_to("hurt", {"knockback_dir": knockback_dir})


func _on_died() -> void:
	velocity = Vector2.ZERO
	position = _spawn_position
	if _health_component != null:
		_health_component.reset_health(1.0)
	play_hurt_flash()
	if _state_machine != null:
		_state_machine.transition_to("idle")


func _on_item_drop_requested(item_data: Resource, amount: int) -> void:
	if not (item_data is ItemData) or amount <= 0:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
	drop.item_data = item_data as ItemData
	drop.quantity = amount
	drop.position = position + facing_direction * 14.0
	parent_node.call_deferred("add_child", drop)
