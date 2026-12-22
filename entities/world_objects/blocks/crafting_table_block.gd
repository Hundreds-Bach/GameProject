class_name CraftingTableBlock
extends FunctionalBlock


func interact(_player: Node) -> void:
	EventBus.crafting_table_opened.emit(self)
