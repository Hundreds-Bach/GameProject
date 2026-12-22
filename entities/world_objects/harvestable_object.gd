class_name HarvestableObject
extends StaticBody2D

signal destroyed(harvestable: HarvestableObject)

enum HitEffectiveness {
	EFFECTIVE,
	INEFFECTIVE,
	REJECTED,
}

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")
const DURABILITY_BAR_SCENE: PackedScene = preload("res://ui/world_durability_bar.tscn")
const BARE_HAND_SOFT_DAMAGE: int = 5
const BARE_HAND_HARD_DAMAGE: int = 2
const COLOR_EFFECTIVE_POPUP: Color = Color(1.0, 0.96, 0.72, 1.0)
const COLOR_INEFFECTIVE_POPUP: Color = Color(0.72, 0.76, 0.80, 1.0)
const COLOR_REJECTED_POPUP: Color = Color(0.65, 0.68, 0.72, 1.0)
const COLOR_ROCK_SPARKS: Color = Color(0.95, 0.90, 0.58, 1.0)
const COLOR_WOOD_SPLINTERS: Color = Color(0.66, 0.46, 0.26, 1.0)

@export var data: HarvestableData = null
@export var bar_offset: Vector2 = Vector2(14.0, -14.0)
@export var drop_scatter_radius: float = 16.0

var current_durability: int = 0
var _is_destroyed: bool = false
var _hit_tween: Tween = null
var _visuals: Node2D = null
var _visuals_base_position: Vector2 = Vector2.ZERO
var _durability_bar: WorldDurabilityBar = null


func _ready() -> void:
	add_to_group("harvestable")
	_visuals = get_node_or_null("Visuals") as Node2D
	_setup_durability_bar()

	if data == null:
		push_warning("HarvestableObject '%s': HarvestableData resource is not assigned." % get_path())
		return

	if data.max_durability <= 0:
		push_warning("HarvestableObject '%s': max_durability must be > 0." % get_path())
		return

	current_durability = data.max_durability
	_durability_bar.set_durability(current_durability, data.max_durability)


func apply_harvest_hit(tool_item: ItemData) -> Dictionary:
	if _is_destroyed:
		return {"damage": 0, "effectiveness": HitEffectiveness.REJECTED}

	if data == null or data.max_durability <= 0:
		push_warning("HarvestableObject '%s': cannot apply harvest hit without valid HarvestableData." % get_path())
		return {"damage": 0, "effectiveness": HitEffectiveness.REJECTED}

	var attacker_tier: int = tool_item.tool_tier if tool_item != null else 0
	var attacker_category: ItemData.ToolCategory = tool_item.tool_category if tool_item != null else ItemData.ToolCategory.NONE

	# Strict rock-immunity: Bare hands, non-tools, and Swords deal 0 (REJECTED) to PICKAXE resources
	if data.preferred_tool == ItemData.ToolCategory.PICKAXE and (
		tool_item == null
		or attacker_category == ItemData.ToolCategory.NONE
		or attacker_category == ItemData.ToolCategory.SWORD
	):
		_play_ineffective_feedback()
		if _durability_bar != null:
			_durability_bar.flash_rejected()
		_spawn_hit_sparks(HitEffectiveness.REJECTED)
		_spawn_damage_popup(0, HitEffectiveness.REJECTED)
		return {"damage": 0, "effectiveness": HitEffectiveness.REJECTED}

	if attacker_tier < data.min_tool_tier:
		_play_ineffective_feedback()
		if _durability_bar != null:
			_durability_bar.flash_rejected()
		_spawn_hit_sparks(HitEffectiveness.REJECTED)
		_spawn_damage_popup(0, HitEffectiveness.REJECTED)
		return {"damage": 0, "effectiveness": HitEffectiveness.REJECTED}

	var dealt_damage: int = 0
	var effectiveness: HitEffectiveness = HitEffectiveness.INEFFECTIVE

	if tool_item != null and tool_item.tool_power > 0 and attacker_category != ItemData.ToolCategory.SWORD:
		if data.preferred_tool == ItemData.ToolCategory.NONE or attacker_category == data.preferred_tool:
			dealt_damage = tool_item.tool_power
			effectiveness = HitEffectiveness.EFFECTIVE
		else:
			if tool_item.wrong_tool_power > 0:
				dealt_damage = tool_item.wrong_tool_power
			else:
				dealt_damage = maxi(1, int(round(float(tool_item.tool_power) * data.wrong_tool_multiplier)))
			effectiveness = HitEffectiveness.INEFFECTIVE
	else:
		# Bare-handed, non-tool, or Sword against soft resources (AXE / NONE)
		dealt_damage = BARE_HAND_SOFT_DAMAGE
		effectiveness = HitEffectiveness.INEFFECTIVE

	current_durability = maxi(0, current_durability - dealt_damage)
	var is_muted_hit: bool = effectiveness != HitEffectiveness.EFFECTIVE
	if _durability_bar != null:
		_durability_bar.set_durability(current_durability, data.max_durability, is_muted_hit)

	if effectiveness == HitEffectiveness.EFFECTIVE:
		_play_effective_feedback()
	else:
		_play_ineffective_feedback()

	_spawn_hit_sparks(effectiveness)
	_spawn_damage_popup(dealt_damage, effectiveness)

	if current_durability <= 0:
		_is_destroyed = true
		_spawn_drops()
		destroyed.emit(self)
		queue_free()

	return {"damage": dealt_damage, "effectiveness": effectiveness}


func _setup_durability_bar() -> void:
	_durability_bar = get_node_or_null("WorldDurabilityBar") as WorldDurabilityBar
	if _durability_bar == null:
		_durability_bar = DURABILITY_BAR_SCENE.instantiate() as WorldDurabilityBar
		add_child(_durability_bar)
	_durability_bar.position = bar_offset


func _play_effective_feedback() -> void:
	if _visuals == null:
		return

	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_visuals.position = _visuals_base_position
	_visuals.modulate = Color(1.55, 1.55, 1.55, 1.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_visuals, "modulate", Color.WHITE, 0.14)
	_hit_tween.tween_property(_visuals, "position:x", _visuals_base_position.x + 3.0, 0.04)
	_hit_tween.chain().tween_property(_visuals, "position:x", _visuals_base_position.x - 3.0, 0.05)
	_hit_tween.chain().tween_property(_visuals, "position:x", _visuals_base_position.x, 0.04)


func _play_ineffective_feedback() -> void:
	if _visuals == null:
		return

	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_visuals.position = _visuals_base_position
	_visuals.modulate = Color(0.85, 0.88, 0.92, 1.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_visuals, "modulate", Color.WHITE, 0.10)
	_hit_tween.tween_property(_visuals, "position:x", _visuals_base_position.x + 1.2, 0.025)
	_hit_tween.chain().tween_property(_visuals, "position:x", _visuals_base_position.x - 1.2, 0.025)
	_hit_tween.chain().tween_property(_visuals, "position:x", _visuals_base_position.x, 0.025)


func _get_world_spawn_parent() -> Node:
	return get_parent()


func _get_world_spawn_position() -> Vector2:
	return position


func _get_hit_fx_offset() -> Vector2:
	return Vector2.ZERO


func _spawn_hit_sparks(effectiveness: HitEffectiveness) -> void:
	var parent_node: Node = _get_world_spawn_parent()
	if parent_node == null:
		return

	var sparks: HitSparks = HitSparks.new()
	var is_rock: bool = data != null and data.preferred_tool == ItemData.ToolCategory.PICKAXE
	var spark_color: Color = COLOR_ROCK_SPARKS if is_rock else COLOR_WOOD_SPLINTERS
	var count: int = 10 if effectiveness != HitEffectiveness.EFFECTIVE and is_rock else 7
	sparks.configure(spark_color, count)
	sparks.position = _get_world_spawn_position() + Vector2(0.0, -10.0) + _get_hit_fx_offset()
	parent_node.call_deferred("add_child", sparks)


func _spawn_damage_popup(amount: int, effectiveness: HitEffectiveness) -> void:
	var parent_node: Node = _get_world_spawn_parent()
	if parent_node == null:
		return

	var popup: DamagePopup = DamagePopup.new()
	var color: Color = COLOR_EFFECTIVE_POPUP
	match effectiveness:
		HitEffectiveness.INEFFECTIVE:
			color = COLOR_INEFFECTIVE_POPUP
		HitEffectiveness.REJECTED:
			color = COLOR_REJECTED_POPUP
	popup.setup(amount, color)
	popup.position = _get_world_spawn_position() + Vector2(randf_range(-4.0, 4.0), -24.0) + _get_hit_fx_offset()
	parent_node.call_deferred("add_child", popup)


func _spawn_drops() -> void:
	if data == null:
		return

	var resolved_drop: ItemData = data.drop_item
	if resolved_drop == null and not data.drop_item_path.is_empty() and ResourceLoader.exists(data.drop_item_path):
		var loaded: Resource = ResourceLoader.load(data.drop_item_path)
		if loaded is ItemData:
			resolved_drop = loaded as ItemData

	if resolved_drop == null:
		return

	var parent_node: Node = _get_world_spawn_parent()
	if parent_node == null:
		return

	var base_pos: Vector2 = _get_world_spawn_position()
	var low: int = mini(data.drop_min, data.drop_max)
	var high: int = maxi(data.drop_min, data.drop_max)
	var drop_count: int = randi_range(maxi(0, low), maxi(0, high))

	for _i: int in range(drop_count):
		var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
		drop.item_data = resolved_drop
		drop.quantity = 1
		var angle: float = randf() * TAU
		var distance: float = randf_range(6.0, maxf(6.0, drop_scatter_radius))
		var offset: Vector2 = Vector2(cos(angle) * distance, sin(angle) * distance * 0.7)
		drop.position = base_pos + offset
		parent_node.call_deferred("add_child", drop)
