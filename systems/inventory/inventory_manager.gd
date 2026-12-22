extends Node

const HOTBAR_SIZE: int = 8
const MAIN_INVENTORY_SIZE: int = 24
const TOTAL_SLOTS: int = 32
const CRAFTING_2X2_SIZE: int = 4
const CRAFTING_3X3_SIZE: int = 9

var slots: Array[InventorySlot] = []
var selected_hotbar_index: int = 0
var held_slot: InventorySlot = InventorySlot.new()
var crafting_grid_2x2: Array[InventorySlot] = []
var crafting_output_2x2: InventorySlot = InventorySlot.new()
var crafting_grid_3x3: Array[InventorySlot] = []
var crafting_output_3x3: InventorySlot = InventorySlot.new()

var is_inventory_open: bool = false
var is_crafting_table_open: bool = false

var _last_pickup_index: int = -1
var _current_recipe_2x2: RecipeData = null
var _current_recipe_3x3: RecipeData = null


func _init() -> void:
	_initialize_slots()


func _initialize_slots() -> void:
	if slots.size() != TOTAL_SLOTS:
		slots.clear()
		for _i: int in range(TOTAL_SLOTS):
			slots.append(InventorySlot.new())

	if crafting_grid_2x2.size() != CRAFTING_2X2_SIZE:
		crafting_grid_2x2.clear()
		for _i: int in range(CRAFTING_2X2_SIZE):
			crafting_grid_2x2.append(InventorySlot.new())

	if crafting_grid_3x3.size() != CRAFTING_3X3_SIZE:
		crafting_grid_3x3.clear()
		for _i: int in range(CRAFTING_3X3_SIZE):
			crafting_grid_3x3.append(InventorySlot.new())


func is_any_ui_open() -> bool:
	return is_inventory_open or is_crafting_table_open


func set_inventory_open(open: bool) -> void:
	is_inventory_open = open


func open_crafting_table() -> void:
	if is_inventory_open:
		is_inventory_open = false
		return_held_item()
		clear_crafting_2x2_to_inventory()
		EventBus.inventory_toggled.emit(false)
	is_crafting_table_open = true


func close_crafting_table() -> void:
	if not is_crafting_table_open:
		return
	is_crafting_table_open = false
	return_held_item()
	_clear_crafting_grid_to_inventory(crafting_grid_3x3, crafting_output_3x3, 3)
	EventBus.crafting_table_closed.emit()


func get_slot(index: int) -> InventorySlot:
	_initialize_slots()
	if index < 0 or index >= TOTAL_SLOTS:
		return null
	return slots[index]


func get_crafting_2x2_slot(index: int) -> InventorySlot:
	_initialize_slots()
	if index < 0 or index >= CRAFTING_2X2_SIZE:
		return null
	return crafting_grid_2x2[index]


func get_crafting_2x2_slots() -> Array[InventorySlot]:
	_initialize_slots()
	return crafting_grid_2x2


func get_crafting_3x3_slot(index: int) -> InventorySlot:
	_initialize_slots()
	if index < 0 or index >= CRAFTING_3X3_SIZE:
		return null
	return crafting_grid_3x3[index]


func get_crafting_3x3_slots() -> Array[InventorySlot]:
	_initialize_slots()
	return crafting_grid_3x3


func can_fit_item(item: ItemData, amount: int) -> bool:
	if item == null or amount <= 0:
		return false

	_initialize_slots()
	var max_stack: int = maxi(1, item.max_stack)
	var capacity: int = 0
	for slot: InventorySlot in slots:
		if slot.is_empty():
			capacity += max_stack
		elif slot.can_stack(item):
			capacity += max_stack - slot.quantity
		if capacity >= amount:
			return true
	return false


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
	var prev_selected_item: ItemData = get_selected_item()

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
	_emit_selection_if_changed(prev_selected_item)
	return true


func left_click_slot(slot_index: int) -> void:
	var target: InventorySlot = get_slot(slot_index)
	if target == null:
		return

	if held_slot.is_empty() and target.is_empty():
		return

	var prev_selected_item: ItemData = get_selected_item()
	_apply_left_click_on_slot(target, slot_index)

	EventBus.inventory_updated.emit()
	EventBus.held_slot_changed.emit()
	_emit_selection_if_changed(prev_selected_item)


func right_click_slot(slot_index: int) -> void:
	var target: InventorySlot = get_slot(slot_index)
	if target == null:
		return

	var prev_selected_item: ItemData = get_selected_item()
	var changed: bool = _apply_right_click_on_slot(target, slot_index)

	if changed:
		EventBus.inventory_updated.emit()
		EventBus.held_slot_changed.emit()
		_emit_selection_if_changed(prev_selected_item)


func left_click_crafting_2x2_slot(grid_index: int) -> void:
	_left_click_crafting_grid(crafting_grid_2x2, grid_index, 2)


func right_click_crafting_2x2_slot(grid_index: int) -> void:
	_right_click_crafting_grid(crafting_grid_2x2, grid_index, 2)


func quick_transfer_crafting_2x2_slot(grid_index: int) -> void:
	_quick_transfer_crafting_grid(crafting_grid_2x2, grid_index, 2)


func click_crafting_2x2_output(shift_pressed: bool) -> void:
	_click_crafting_output(crafting_grid_2x2, 2, shift_pressed)


func clear_crafting_2x2_to_inventory() -> void:
	_clear_crafting_grid_to_inventory(crafting_grid_2x2, crafting_output_2x2, 2)


func left_click_crafting_3x3_slot(grid_index: int) -> void:
	_left_click_crafting_grid(crafting_grid_3x3, grid_index, 3)


func right_click_crafting_3x3_slot(grid_index: int) -> void:
	_right_click_crafting_grid(crafting_grid_3x3, grid_index, 3)


func quick_transfer_crafting_3x3_slot(grid_index: int) -> void:
	_quick_transfer_crafting_grid(crafting_grid_3x3, grid_index, 3)


func click_crafting_3x3_output(shift_pressed: bool) -> void:
	_click_crafting_output(crafting_grid_3x3, 3, shift_pressed)


func quick_transfer_slot(slot_index: int) -> void:
	var source: InventorySlot = get_slot(slot_index)
	if source == null or source.is_empty():
		return

	var prev_selected_item: ItemData = get_selected_item()
	var start_idx: int = HOTBAR_SIZE if slot_index < HOTBAR_SIZE else 0
	var end_idx: int = TOTAL_SLOTS if slot_index < HOTBAR_SIZE else HOTBAR_SIZE

	var item: ItemData = source.item
	var max_stack: int = maxi(1, item.max_stack)
	var remaining: int = source.quantity
	var moved_any: bool = false

	# 1. Stack into matching destination slots first
	for i: int in range(start_idx, end_idx):
		if remaining <= 0:
			break
		var dest: InventorySlot = slots[i]
		if dest.can_stack(item):
			var space: int = max_stack - dest.quantity
			var to_move: int = mini(remaining, space)
			if to_move > 0:
				dest.quantity += to_move
				remaining -= to_move
				moved_any = true

	# 2. Place remaining into empty destination slots
	for i: int in range(start_idx, end_idx):
		if remaining <= 0:
			break
		var dest: InventorySlot = slots[i]
		if dest.is_empty():
			var to_move: int = mini(remaining, max_stack)
			dest.item = item
			dest.quantity = to_move
			remaining -= to_move
			moved_any = true

	if moved_any:
		if remaining <= 0:
			source.clear()
		else:
			source.quantity = remaining
		EventBus.inventory_updated.emit()
		_emit_selection_if_changed(prev_selected_item)


func return_held_item() -> void:
	if held_slot.is_empty():
		_last_pickup_index = -1
		return

	var prev_selected_item: ItemData = get_selected_item()
	var item: ItemData = held_slot.item
	var remaining: int = held_slot.quantity
	var max_stack: int = maxi(1, item.max_stack)
	var origin_index: int = _last_pickup_index

	held_slot.clear()
	_last_pickup_index = -1

	var origin_slot: InventorySlot = get_slot(origin_index)
	if origin_slot != null:
		if origin_slot.is_empty():
			var to_place: int = mini(remaining, max_stack)
			origin_slot.item = item
			origin_slot.quantity = to_place
			remaining -= to_place
		elif origin_slot.can_stack(item):
			var space: int = max_stack - origin_slot.quantity
			var to_place: int = mini(remaining, space)
			origin_slot.quantity += to_place
			remaining -= to_place

	if remaining > 0:
		remaining = add_item(item, remaining)

	if remaining > 0:
		EventBus.item_drop_requested.emit(item, remaining)

	EventBus.inventory_updated.emit()
	EventBus.held_slot_changed.emit()
	_emit_selection_if_changed(prev_selected_item)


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


func consume_selected_hotbar_item(amount: int = 1) -> bool:
	if amount <= 0:
		return false
	_initialize_slots()
	if selected_hotbar_index < 0 or selected_hotbar_index >= HOTBAR_SIZE:
		return false
	var slot: InventorySlot = slots[selected_hotbar_index]
	if slot == null or slot.is_empty() or slot.quantity < amount:
		return false

	var prev_selected_item: ItemData = get_selected_item()
	slot.quantity -= amount
	if slot.quantity <= 0:
		slot.clear()

	EventBus.inventory_updated.emit()
	_emit_selection_if_changed(prev_selected_item)
	return true


func _left_click_crafting_grid(grid: Array[InventorySlot], grid_index: int, grid_size: int) -> void:
	_initialize_slots()
	if grid_index < 0 or grid_index >= grid.size():
		return
	var target: InventorySlot = grid[grid_index]
	if target == null or (held_slot.is_empty() and target.is_empty()):
		return

	_apply_left_click_on_slot(target, -1)
	_update_crafting_output(grid_size)
	EventBus.inventory_updated.emit()
	EventBus.held_slot_changed.emit()


func _right_click_crafting_grid(grid: Array[InventorySlot], grid_index: int, grid_size: int) -> void:
	_initialize_slots()
	if grid_index < 0 or grid_index >= grid.size():
		return
	var target: InventorySlot = grid[grid_index]
	if target == null:
		return

	var changed: bool = _apply_right_click_on_slot(target, -1)
	if changed:
		_update_crafting_output(grid_size)
		EventBus.inventory_updated.emit()
		EventBus.held_slot_changed.emit()


func _quick_transfer_crafting_grid(grid: Array[InventorySlot], grid_index: int, grid_size: int) -> void:
	_initialize_slots()
	if grid_index < 0 or grid_index >= grid.size():
		return
	var source: InventorySlot = grid[grid_index]
	if source == null or source.is_empty():
		return

	var item: ItemData = source.item
	var amount: int = source.quantity
	var leftover: int = add_item(item, amount)
	if leftover != amount:
		if leftover <= 0:
			source.clear()
		else:
			source.quantity = leftover
		_update_crafting_output(grid_size)
		EventBus.inventory_updated.emit()


func _click_crafting_output(grid: Array[InventorySlot], grid_size: int, shift_pressed: bool) -> void:
	var active_recipe: RecipeData = _get_active_recipe(grid_size)
	if active_recipe == null or active_recipe.output_item == null:
		return

	if shift_pressed:
		var crafted_any: bool = false
		while active_recipe != null and active_recipe.output_item != null:
			var out_item: ItemData = active_recipe.output_item
			var out_amount: int = maxi(1, active_recipe.output_amount)
			if not can_fit_item(out_item, out_amount):
				break
			add_item(out_item, out_amount)
			CraftingManager.consume_ingredients_once(grid)
			_update_crafting_output(grid_size)
			active_recipe = _get_active_recipe(grid_size)
			crafted_any = true
		if crafted_any:
			EventBus.inventory_updated.emit()
		return

	var out_item: ItemData = active_recipe.output_item
	var out_amount: int = maxi(1, active_recipe.output_amount)
	var max_stack: int = maxi(1, out_item.max_stack)

	if held_slot.is_empty():
		held_slot.item = out_item
		held_slot.quantity = out_amount
		_last_pickup_index = -1
	elif held_slot.matches_item(out_item) and held_slot.quantity + out_amount <= max_stack:
		held_slot.quantity += out_amount
	else:
		return

	CraftingManager.consume_ingredients_once(grid)
	_update_crafting_output(grid_size)
	EventBus.inventory_updated.emit()
	EventBus.held_slot_changed.emit()


func _clear_crafting_grid_to_inventory(grid: Array[InventorySlot], output_slot: InventorySlot, grid_size: int) -> void:
	_initialize_slots()
	var changed: bool = false
	for slot: InventorySlot in grid:
		if not slot.is_empty():
			var item: ItemData = slot.item
			var qty: int = slot.quantity
			slot.clear()
			changed = true
			var leftover: int = add_item(item, qty)
			if leftover > 0:
				EventBus.item_drop_requested.emit(item, leftover)

	if changed or not output_slot.is_empty():
		_update_crafting_output(grid_size)
		EventBus.inventory_updated.emit()


func _get_active_recipe(grid_size: int) -> RecipeData:
	if grid_size == 3:
		return _current_recipe_3x3
	return _current_recipe_2x2


func _update_crafting_output(grid_size: int) -> void:
	if grid_size == 3:
		_current_recipe_3x3 = CraftingManager.find_matching_recipe(crafting_grid_3x3, 3)
		if _current_recipe_3x3 != null and _current_recipe_3x3.output_item != null:
			crafting_output_3x3.item = _current_recipe_3x3.output_item
			crafting_output_3x3.quantity = maxi(1, _current_recipe_3x3.output_amount)
		else:
			crafting_output_3x3.clear()
	else:
		_current_recipe_2x2 = CraftingManager.find_matching_recipe(crafting_grid_2x2, 2)
		if _current_recipe_2x2 != null and _current_recipe_2x2.output_item != null:
			crafting_output_2x2.item = _current_recipe_2x2.output_item
			crafting_output_2x2.quantity = maxi(1, _current_recipe_2x2.output_amount)
		else:
			crafting_output_2x2.clear()


func _apply_left_click_on_slot(target: InventorySlot, pickup_origin_index: int) -> void:
	if held_slot.is_empty():
		held_slot.item = target.item
		held_slot.quantity = target.quantity
		target.clear()
		_last_pickup_index = pickup_origin_index
	elif target.is_empty():
		target.item = held_slot.item
		target.quantity = held_slot.quantity
		held_slot.clear()
		_last_pickup_index = -1
	elif target.can_stack(held_slot.item):
		var max_stack: int = maxi(1, target.item.max_stack)
		var space: int = max_stack - target.quantity
		var to_move: int = mini(held_slot.quantity, space)
		target.quantity += to_move
		held_slot.quantity -= to_move
		if held_slot.quantity <= 0:
			held_slot.clear()
			_last_pickup_index = -1
	else:
		var temp_item: ItemData = target.item
		var temp_qty: int = target.quantity
		target.item = held_slot.item
		target.quantity = held_slot.quantity
		held_slot.item = temp_item
		held_slot.quantity = temp_qty
		_last_pickup_index = pickup_origin_index


func _apply_right_click_on_slot(target: InventorySlot, pickup_origin_index: int) -> bool:
	if held_slot.is_empty():
		if not target.is_empty():
			var take_amount: int = int(ceil(float(target.quantity) / 2.0))
			held_slot.item = target.item
			held_slot.quantity = take_amount
			target.quantity -= take_amount
			if target.quantity <= 0:
				target.clear()
			_last_pickup_index = pickup_origin_index
			return true
		return false

	if target.is_empty():
		target.item = held_slot.item
		target.quantity = 1
		held_slot.quantity -= 1
		if held_slot.quantity <= 0:
			held_slot.clear()
			_last_pickup_index = -1
		return true

	if target.can_stack(held_slot.item):
		target.quantity += 1
		held_slot.quantity -= 1
		if held_slot.quantity <= 0:
			held_slot.clear()
			_last_pickup_index = -1
		return true

	return false


func _emit_selection_if_changed(prev_selected_item: ItemData) -> void:
	var current_selected_item: ItemData = get_selected_item()
	if prev_selected_item != current_selected_item:
		EventBus.hotbar_selection_changed.emit(selected_hotbar_index, current_selected_item)
