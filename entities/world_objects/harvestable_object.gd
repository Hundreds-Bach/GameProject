class_name HarvestableObject
extends StaticBody2D

const ITEM_DROP_SCENE: PackedScene = preload("res://entities/world_objects/item_drop.tscn")
const DURABILITY_BAR_SCENE: PackedScene = preload("res://ui/world_durability_bar.tscn")

@export var data: HarvestableData = null
@export var bar_offset: Vector2 = Vector2(14.0, -14.0)
@export var drop_scatter_radius: float = 16.0

var current_durability: int = 0
var _is_destroyed: bool = false
var _hit_tween: Tween = null
var _visuals: Node2D = null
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


func apply_harvest_hit(tool_item: ItemData, bare_hand_damage: int = 10) -> int:
	if _is_destroyed:
		return 0

	if data == null or data.max_durability <= 0:
		push_warning("HarvestableObject '%s': cannot apply harvest hit without valid HarvestableData." % get_path())
		return 0

	var attacker_tier: int = tool_item.tool_tier if tool_item != null else 0
	var attacker_category: ItemData.ToolCategory = tool_item.tool_category if tool_item != null else ItemData.ToolCategory.NONE

	if attacker_tier < data.min_tool_tier:
		_play_rejected_feedback()
		return 0

	var dealt_damage: int = 0
	if tool_item != null and tool_item.tool_power > 0:
		if data.preferred_tool == ItemData.ToolCategory.NONE or attacker_category == data.preferred_tool:
			dealt_damage = tool_item.tool_power
		else:
			dealt_damage = maxi(1, int(round(float(tool_item.tool_power) * data.wrong_tool_multiplier)))
	else:
		if data.preferred_tool == ItemData.ToolCategory.PICKAXE:
			dealt_damage = maxi(1, int(round(float(bare_hand_damage) * data.wrong_tool_multiplier)))
		else:
			dealt_damage = maxi(1, bare_hand_damage)

	current_durability = maxi(0, current_durability - dealt_damage)
	if _durability_bar != null:
		_durability_bar.set_durability(current_durability, data.max_durability)

	_play_hit_feedback()

	if current_durability <= 0:
		_is_destroyed = true
		_spawn_drops()
		queue_free()

	return dealt_damage


func _setup_durability_bar() -> void:
	_durability_bar = get_node_or_null("WorldDurabilityBar") as WorldDurabilityBar
	if _durability_bar == null:
		_durability_bar = DURABILITY_BAR_SCENE.instantiate() as WorldDurabilityBar
		add_child(_durability_bar)
	_durability_bar.position = bar_offset


func _play_hit_feedback() -> void:
	if _visuals == null:
		return

	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_visuals.position = Vector2.ZERO
	_visuals.modulate = Color(1.5, 1.5, 1.5, 1.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_visuals, "modulate", Color.WHITE, 0.14)
	_hit_tween.tween_property(_visuals, "position:x", 2.5, 0.04)
	_hit_tween.chain().tween_property(_visuals, "position:x", -2.5, 0.05)
	_hit_tween.chain().tween_property(_visuals, "position:x", 0.0, 0.04)


func _play_rejected_feedback() -> void:
	if _visuals == null:
		return

	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_visuals.position = Vector2.ZERO
	_visuals.modulate = Color(1.0, 0.65, 0.65, 1.0)

	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_visuals, "modulate", Color.WHITE, 0.12)
	_hit_tween.tween_property(_visuals, "position:x", 1.5, 0.03)
	_hit_tween.chain().tween_property(_visuals, "position:x", -1.5, 0.03)
	_hit_tween.chain().tween_property(_visuals, "position:x", 0.0, 0.03)


func _spawn_drops() -> void:
	if data == null or data.drop_item == null:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var low: int = mini(data.drop_min, data.drop_max)
	var high: int = maxi(data.drop_min, data.drop_max)
	var drop_count: int = randi_range(maxi(0, low), maxi(0, high))

	for _i: int in range(drop_count):
		var drop: ItemDrop = ITEM_DROP_SCENE.instantiate() as ItemDrop
		drop.item_data = data.drop_item
		drop.quantity = 1
		var angle: float = randf() * TAU
		var distance: float = randf_range(6.0, maxf(6.0, drop_scatter_radius))
		var offset: Vector2 = Vector2(cos(angle) * distance, sin(angle) * distance * 0.7)
		drop.position = position + offset
		parent_node.call_deferred("add_child", drop)
