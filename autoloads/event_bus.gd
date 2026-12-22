extends Node

@warning_ignore("unused_signal")
signal inventory_updated()

@warning_ignore("unused_signal")
signal inventory_toggled(is_open: bool)

@warning_ignore("unused_signal")
signal hotbar_selection_changed(index: int, item_data: Resource)

@warning_ignore("unused_signal")
signal held_slot_changed()

@warning_ignore("unused_signal")
signal item_drop_requested(item_data: Resource, amount: int)

@warning_ignore("unused_signal")
signal item_collected(item_data: Resource, amount: int)

@warning_ignore("unused_signal")
signal crafting_requested(recipe_data: Resource)

@warning_ignore("unused_signal")
signal crafting_table_opened(station: Node2D)

@warning_ignore("unused_signal")
signal crafting_table_closed()

@warning_ignore("unused_signal")
signal player_health_changed(current: int, max_health: int)

@warning_ignore("unused_signal")
signal entity_damaged(target: Node, amount: int, knockback_dir: Vector2)
