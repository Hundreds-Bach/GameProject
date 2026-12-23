class_name MobBase
extends CharacterBody2D

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")
const HEALTH_BAR_SCENE: PackedScene = preload("res://ui/world_durability_bar.tscn")
const COLOR_HEALTH_NORMAL: Color = Color(0.905882, 0.298039, 0.235294, 1.0) # #E74C3C
const COLOR_HEALTH_LOW: Color = Color(0.752941, 0.223529, 0.168627, 1.0) # #C0392B
const COLOR_EFFECTIVE_POPUP: Color = Color(1.0, 0.96, 0.72, 1.0)
const COLOR_INEFFECTIVE_POPUP: Color = Color(0.72, 0.76, 0.80, 1.0)
const COLOR_METALLIC_SPARKS: Color = Color(0.95, 0.90, 0.58, 1.0)
const COLOR_ROCK_CHIPS: Color = Color(0.66, 0.69, 0.73, 1.0)
const DEFAULT_ACCELERATION: float = 380.0
const DEFAULT_FRICTION: float = 460.0
const DEFAULT_KNOCKBACK_IMPULSE: float = 135.0

@export var data: MobData = null
@export var health_bar_offset: Vector2 = Vector2(13.0, -14.0)
@export var drop_scatter_radius: float = 14.0
@export var sprite_faces_left_by_default: bool = false

var facing_direction: Vector2 = Vector2.DOWN
var last_knockback_dir: Vector2 = Vector2.ZERO

var _is_dead_handled: bool = false
var _death_finalized: bool = false
var _attack_cooldown_timer: float = 0.0
var _flash_tween: Tween = null
var _visuals: Node2D = null
var _animated_sprite: AnimatedSprite2D = null
var _visual_target: CanvasItem = null
var _facing_indicator: Node2D = null
var _aggro_eyes: CanvasItem = null
var _collision_shape: CollisionShape2D = null
var _health_component: HealthComponent = null
var _state_machine: StateMachine = null
var _health_bar: WorldDurabilityBar = null


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	add_to_group("mob")

	_visuals = get_node_or_null("Visuals") as Node2D
	_animated_sprite = get_node_or_null("Visuals/AnimatedSprite2D") as AnimatedSprite2D
	_visual_target = _animated_sprite if _animated_sprite != null else _visuals
	_facing_indicator = get_node_or_null("Visuals/FacingIndicator") as Node2D
	_aggro_eyes = get_node_or_null("Visuals/AggroEyes") as CanvasItem
	if _aggro_eyes != null:
		_aggro_eyes.visible = false
	_collision_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	_health_component = get_node_or_null("HealthComponent") as HealthComponent
	_state_machine = get_node_or_null("StateMachine") as StateMachine
	_setup_health_bar()

	if data == null:
		push_warning("MobBase '%s': MobData resource is not assigned." % get_path())
		return

	if _health_component != null:
		_health_component.max_health = maxi(1, data.max_health)
		_health_component.current_health = _health_component.max_health
		_health_component.invulnerability_time = 0.15
		_health_component.died.connect(_on_died)

	_update_facing_indicator()
	play_mob_anim("idle")


func _physics_process(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_update_sprite_horizontal_flip()


func get_post_hurt_state_name() -> String:
	if is_hostile():
		return "chase"
	return "flee"


func is_hostile() -> bool:
	return data != null and data.is_hostile


func get_chase_speed() -> float:
	return data.chase_speed if data != null else 65.0


func get_aggro_radius() -> float:
	return data.aggro_radius if data != null else 95.0


func get_deaggro_radius() -> float:
	return data.deaggro_radius if data != null else 150.0


func get_attack_range() -> float:
	return data.attack_range if data != null else 22.0


func get_attack_damage() -> int:
	return data.attack_damage if data != null else 12


func get_attack_windup() -> float:
	return data.attack_windup if data != null else 0.25


func get_attack_cooldown() -> float:
	return data.attack_cooldown if data != null else 1.0


func can_attack() -> bool:
	return _attack_cooldown_timer <= 0.0


func start_attack_cooldown() -> void:
	_attack_cooldown_timer = maxf(0.1, get_attack_cooldown())


func get_target_player() -> Player:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	for node: Node in players:
		if node is Player and is_instance_valid(node):
			return node as Player
	return null


func set_aggro_visual(aggroed: bool) -> void:
	if _aggro_eyes != null:
		_aggro_eyes.visible = aggroed


func set_telegraph_tint(active: bool) -> void:
	if _visual_target == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_visual_target.modulate = Color(1.5, 0.72, 0.45, 1.0) if active else Color.WHITE


func is_dying_or_dead() -> bool:
	return _is_dead_handled or (_health_component != null and _health_component.is_dead())


func play_mob_anim(anim_name: String) -> void:
	if _animated_sprite == null or _animated_sprite.sprite_frames == null:
		return
	var target_anim: StringName = StringName(anim_name)
	if not _animated_sprite.sprite_frames.has_animation(target_anim):
		return
	var is_looping: bool = _animated_sprite.sprite_frames.get_animation_loop(target_anim)
	if not is_looping:
		_animated_sprite.frame = 0
		_animated_sprite.play(target_anim)
	elif _animated_sprite.animation != target_anim or not _animated_sprite.is_playing():
		_animated_sprite.play(target_anim)


func set_mob_anim_frame(anim_name: String, frame_index: int) -> bool:
	if _animated_sprite == null or _animated_sprite.sprite_frames == null:
		return false
	var target_anim: StringName = StringName(anim_name)
	if not _animated_sprite.sprite_frames.has_animation(target_anim):
		return false
	var frame_count: int = _animated_sprite.sprite_frames.get_frame_count(target_anim)
	if frame_count <= 0:
		return false
	_animated_sprite.animation = target_anim
	_animated_sprite.pause()
	_animated_sprite.frame = clampi(frame_index, 0, frame_count - 1)
	return true


func set_sprite_facing_x(dir_x: float) -> void:
	if _animated_sprite == null or absf(dir_x) <= 0.001:
		return
	if sprite_faces_left_by_default:
		_animated_sprite.flip_h = dir_x > 0.0
	else:
		_animated_sprite.flip_h = dir_x < 0.0


func _update_sprite_horizontal_flip() -> void:
	if _animated_sprite == null:
		return
	if absf(velocity.x) > 1.0:
		set_sprite_facing_x(velocity.x)


func get_move_speed() -> float:
	if data != null:
		return data.move_speed
	return 35.0


func get_flee_speed() -> float:
	if data != null:
		return data.flee_speed
	return 65.0


func get_knockback_scale() -> float:
	if data != null:
		return clampf(1.0 - data.knockback_resistance, 0.0, 1.0)
	return 1.0


func set_facing_direction(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_direction = dir.normalized()
	_update_facing_indicator()


func apply_combat_hit(weapon: ItemData, knockback_dir: Vector2) -> Dictionary:
	if _is_dead_handled or _health_component == null or _health_component.is_dead():
		return {"damage": 0, "effectiveness": HarvestableObject.HitEffectiveness.REJECTED}

	if data == null:
		push_warning("MobBase '%s': cannot apply combat hit without MobData." % get_path())
		return {"damage": 0, "effectiveness": HarvestableObject.HitEffectiveness.REJECTED}

	var dealt_damage: int = 5
	var effectiveness: int = HarvestableObject.HitEffectiveness.EFFECTIVE

	if data.body_material == MobData.BodyMaterial.FLESH:
		if weapon == null or weapon.tool_category == ItemData.ToolCategory.NONE:
			dealt_damage = 5
			effectiveness = HarvestableObject.HitEffectiveness.EFFECTIVE
		elif weapon.tool_category == ItemData.ToolCategory.SWORD or weapon.tool_category == ItemData.ToolCategory.AXE:
			dealt_damage = maxi(1, weapon.combat_damage_flesh)
			effectiveness = HarvestableObject.HitEffectiveness.EFFECTIVE
		else:
			dealt_damage = maxi(1, weapon.combat_damage_flesh)
			effectiveness = HarvestableObject.HitEffectiveness.INEFFECTIVE
	else:
		if weapon != null and weapon.tool_category == ItemData.ToolCategory.PICKAXE:
			dealt_damage = maxi(1, weapon.combat_damage_stone)
			effectiveness = HarvestableObject.HitEffectiveness.EFFECTIVE
		elif weapon != null and (weapon.tool_category == ItemData.ToolCategory.SWORD or weapon.tool_category == ItemData.ToolCategory.AXE):
			dealt_damage = maxi(1, weapon.combat_damage_stone)
			effectiveness = HarvestableObject.HitEffectiveness.INEFFECTIVE
		else:
			dealt_damage = 1
			effectiveness = HarvestableObject.HitEffectiveness.INEFFECTIVE

	var dir: Vector2 = knockback_dir.normalized() if knockback_dir.length_squared() >= 0.0001 else Vector2.DOWN
	if not _health_component.take_damage(dealt_damage, dir):
		return {"damage": 0, "effectiveness": effectiveness}

	last_knockback_dir = dir
	EventBus.entity_damaged.emit(self, dealt_damage, dir)

	var is_muted: bool = effectiveness != HarvestableObject.HitEffectiveness.EFFECTIVE
	if _health_bar != null:
		_health_bar.set_durability(_health_component.current_health, _health_component.max_health, is_muted)

	_spawn_damage_popup(dealt_damage, effectiveness)
	if data.body_material == MobData.BodyMaterial.STONE:
		if is_muted:
			_spawn_sparks(COLOR_METALLIC_SPARKS, 9)
		else:
			_spawn_sparks(COLOR_ROCK_CHIPS, 12)
	play_hit_flash()

	if not _health_component.is_dead() and _state_machine != null:
		_state_machine.transition_to("hurt", {"knockback_dir": dir})

	return {"damage": dealt_damage, "effectiveness": effectiveness}


func play_hit_flash() -> void:
	if _visual_target == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_visual_target.modulate = Color(1.7, 1.7, 1.7, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_visual_target, "modulate", Color.WHITE, 0.14)


func _setup_health_bar() -> void:
	_health_bar = get_node_or_null("WorldHealthBar") as WorldDurabilityBar
	if _health_bar == null:
		_health_bar = HEALTH_BAR_SCENE.instantiate() as WorldDurabilityBar
		_health_bar.name = "WorldHealthBar"
		add_child(_health_bar)
	_health_bar.normal_color = COLOR_HEALTH_NORMAL
	_health_bar.low_color = COLOR_HEALTH_LOW
	_health_bar.position = health_bar_offset


func _update_facing_indicator() -> void:
	if _facing_indicator == null:
		return
	_facing_indicator.position = Vector2(0.0, -8.0) + facing_direction * 9.0


func _spawn_damage_popup(amount: int, effectiveness: int) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var popup: DamagePopup = DamagePopup.new()
	var color: Color = COLOR_EFFECTIVE_POPUP if effectiveness == HarvestableObject.HitEffectiveness.EFFECTIVE else COLOR_INEFFECTIVE_POPUP
	popup.setup(amount, color)
	popup.position = position + Vector2(randf_range(-4.0, 4.0), -20.0)
	parent_node.call_deferred("add_child", popup)


func _spawn_sparks(spark_color: Color, count: int) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var sparks: HitSparks = HitSparks.new()
	sparks.configure(spark_color, count)
	sparks.position = position + Vector2(0.0, -10.0)
	parent_node.call_deferred("add_child", sparks)


func _on_died() -> void:
	if _is_dead_handled:
		return
	_is_dead_handled = true

	remove_from_group("mob")
	velocity = Vector2.ZERO
	set_physics_process(false)
	set_aggro_visual(false)
	set_telegraph_tint(false)

	if _collision_shape != null:
		_collision_shape.set_deferred("disabled", true)

	if _health_bar != null:
		_health_bar.visible = false

	if _state_machine != null:
		if _state_machine.current_state != null:
			_state_machine.current_state.exit()
			_state_machine.current_state = null
		_state_machine.set_process(false)
		_state_machine.set_physics_process(false)
		_state_machine.set_process_unhandled_input(false)

	if _animated_sprite != null and _animated_sprite.sprite_frames != null and _animated_sprite.sprite_frames.has_animation(&"death"):
		if not _animated_sprite.animation_finished.is_connected(_on_death_animation_finished):
			_animated_sprite.animation_finished.connect(_on_death_animation_finished, CONNECT_ONE_SHOT)
		_animated_sprite.frame = 0
		_animated_sprite.play(&"death")
		if is_inside_tree():
			var fallback_timer: SceneTreeTimer = get_tree().create_timer(1.2)
			fallback_timer.timeout.connect(_finalize_death, CONNECT_ONE_SHOT)
		return

	_finalize_death()


func _on_death_animation_finished() -> void:
	_finalize_death()


func _finalize_death() -> void:
	if _death_finalized:
		return
	_death_finalized = true
	_spawn_drops()
	queue_free()


func _spawn_drops() -> void:
	if data == null:
		return
	_spawn_drop_group(data.drop_item, data.drop_min, data.drop_max)
	_spawn_drop_group(data.bonus_drop_item, data.bonus_drop_min, data.bonus_drop_max)


func _spawn_drop_group(item: ItemData, min_count: int, max_count: int) -> void:
	if item == null:
		return
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var low: int = mini(min_count, max_count)
	var high: int = maxi(min_count, max_count)
	var drop_count: int = randi_range(maxi(0, low), maxi(0, high))

	for _i: int in range(drop_count):
		var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
		drop.item_data = item
		drop.quantity = 1
		var angle: float = randf() * TAU
		var distance: float = randf_range(5.0, maxf(5.0, drop_scatter_radius))
		drop.position = position + Vector2(cos(angle) * distance, sin(angle) * distance * 0.7)
		parent_node.call_deferred("add_child", drop)
