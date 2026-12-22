class_name InventorySlot
extends RefCounted

var item: ItemData = null
var quantity: int = 0


func is_empty() -> bool:
	return item == null or quantity <= 0


func matches_item(other_item: ItemData) -> bool:
	if item == null or other_item == null:
		return false
	if item == other_item:
		return true
	return not item.id.is_empty() and item.id == other_item.id


func can_stack(other_item: ItemData) -> bool:
	if is_empty() or other_item == null:
		return false
	if not matches_item(other_item):
		return false
	var limit: int = maxi(1, item.max_stack)
	return quantity < limit


func clear() -> void:
	item = null
	quantity = 0
