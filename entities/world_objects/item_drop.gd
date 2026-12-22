class_name ItemDrop
extends Area2D

const BOB_SPEED: float = 4.0
const BOB_AMPLITUDE: float = 1.5

@export var item_data: ItemData = null
@export var quantity: int = 1

var _bob_time: float = 0.0

@onready var _visual_pivot: Node2D = $VisualPivot
@onready var _box: ColorRect = $VisualPivot/Box


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitorable = true
	monitoring = false
	_bob_time = randf() * TAU
	_apply_visual_color()


func _process(delta: float) -> void:
	_bob_time += delta
	_visual_pivot.position.y = sin(_bob_time * BOB_SPEED) * BOB_AMPLITUDE


func collect() -> bool:
	if item_data == null or quantity <= 0:
		queue_free()
		return true

	var initial_qty: int = quantity
	var leftover: int = InventoryManager.add_item(item_data, quantity)
	var collected_amount: int = initial_qty - leftover
	if collected_amount > 0:
		EventBus.item_collected.emit(item_data, collected_amount)

	if leftover <= 0:
		queue_free()
		return true

	quantity = leftover
	return false


func _apply_visual_color() -> void:
	if item_data == null:
		_box.color = Color(0.85, 0.85, 0.85, 1.0)
		return

	match item_data.id:
		"wood":
			_box.color = Color(0.58, 0.36, 0.18, 1.0)
		"stone":
			_box.color = Color(0.64, 0.66, 0.68, 1.0)
		"stone_axe":
			_box.color = Color(0.80, 0.86, 0.92, 1.0)
		"stone_pickaxe":
			_box.color = Color(0.52, 0.72, 0.86, 1.0)
		"stone_sword":
			_box.color = Color(0.84, 0.88, 0.92, 1.0)
		"raw_wool":
			_box.color = Color(0.94, 0.92, 0.86, 1.0)
		"raw_leather":
			_box.color = Color(0.68, 0.44, 0.24, 1.0)
		"wolf_fang":
			_box.color = Color(0.95, 0.93, 0.85, 1.0)
		"ancient_core":
			_box.color = Color(0.24, 0.88, 0.94, 1.0)
		_:
			var hash_val: int = absi(item_data.id.hash())
			var hue: float = float(hash_val % 100) / 100.0
			_box.color = Color.from_hsv(hue, 0.45, 0.72, 1.0)
