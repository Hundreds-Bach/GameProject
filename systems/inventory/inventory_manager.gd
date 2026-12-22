extends Node

const HOTBAR_SIZE: int = 8
const MAIN_INVENTORY_SIZE: int = 24
const TOTAL_SLOTS: int = 32

var slots: Array[InventorySlot] = []
var selected_hotbar_index: int = 0


func _init() -> void:
	_initialize_slots()


func _initialize_slots() -> void:
	if slots.size() == TOTAL_SLOTS:
		return
	slots.clear()
	for _i: int in range(TOTAL_SLOTS):
		slots.append(InventorySlot.new())


func select_hotbar_slot(index: int) -> void:
	var clamped: int = clampi(index, 0, HOTBAR_SIZE - 1)
	if selected_hotbar_index == clamped:
		return
	selected_hotbar_index = clamped
	EventBus.inventory_updated.emit()
	EventBus.hotbar_selection_changed.emit(selected_hotbar_index, get_selected_item())


func add_item(item: ItemData, amount: int) -> int:
	if item == null or amount <= 0:
		return maxi(0, amount)

	_initialize_slots()
	var selected_was_empty: bool = slots[selected_hotbar_index].is_empty()
	var max_stack: int = maxi(1, item.max_stack)
	var remaining: int = amount
	var changed: bool = false

	# 1. Stack into existing matching slots (Hotbar 0..7 first, then Main 8..31)
	for slot: InventorySlot in slots:
		if remaining <= 0:
			break
		if slot.can_stack(item):
			var space: int = max_stack - slot.quantity
			var to_add: int = mini(remaining, space)
			if to_add > 0:
				slot.quantity += to_add
				remaining -= to_add
				changed = true

	# 2. Place remaining into first empty slots (Hotbar 0..7 first, then Main 8..31)
	for slot: InventorySlot in slots:
		if remaining <= 0:
			break
		if slot.is_empty():
			var to_add: int = mini(remaining, max_stack)
			slot.item = item
			slot.quantity = to_add
			remaining -= to_add
			changed = true

	if changed:
		EventBus.inventory_updated.emit()
		if selected_was_empty and not slots[selected_hotbar_index].is_empty():
			EventBus.hotbar_selection_changed.emit(selected_hotbar_index, get_selected_item())

	return remaining


func remove_item(item: ItemData, amount: int) -> bool:
	if item == null or amount <= 0:
		return false

	_initialize_slots()

	var total_available: int = 0
	for slot: InventorySlot in slots:
		if not slot.is_empty() and slot.matches_item(item):
			total_available += slot.quantity

	if total_available < amount:
		return false

	var remaining: int = amount
	for slot: InventorySlot in slots:
		if remaining <= 0:
			break
		if not slot.is_empty() and slot.matches_item(item):
			var to_remove: int = mini(remaining, slot.quantity)
			slot.quantity -= to_remove
			remaining -= to_remove
			if slot.quantity <= 0:
				slot.clear()

	EventBus.inventory_updated.emit()
	return true


func get_hotbar_slots() -> Array[InventorySlot]:
	_initialize_slots()
	var result: Array[InventorySlot] = []
	for i: int in range(HOTBAR_SIZE):
		result.append(slots[i])
	return result


func get_main_inventory_slots() -> Array[InventorySlot]:
	_initialize_slots()
	var result: Array[InventorySlot] = []
	for i: int in range(HOTBAR_SIZE, TOTAL_SLOTS):
		result.append(slots[i])
	return result


func get_selected_item() -> ItemData:
	_initialize_slots()
	if selected_hotbar_index < 0 or selected_hotbar_index >= HOTBAR_SIZE:
		return null
	var slot: InventorySlot = slots[selected_hotbar_index]
	if slot == null or slot.is_empty():
		return null
	return slot.item
