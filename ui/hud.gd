class_name HUD
extends CanvasLayer

const SLOT_SCENE: PackedScene = preload("res://ui/inventory_slot_ui.tscn")

var is_inventory_open: bool = false

var _hotbar_slot_uis: Array[InventorySlotUI] = []
var _main_slot_uis: Array[InventorySlotUI] = []

@onready var _hotbar_row: HBoxContainer = $Root/HotbarPanel/HotbarMargin/HotbarRow
@onready var _inventory_panel: PanelContainer = $Root/InventoryPanel
@onready var _inventory_grid: GridContainer = $Root/InventoryPanel/InventoryMargin/InventoryVBox/InventoryGrid


func _ready() -> void:
	_build_slot_widgets()
	is_inventory_open = false
	_inventory_panel.visible = false
	EventBus.inventory_updated.connect(_refresh_ui)
	_refresh_ui()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return

	for i: int in range(InventoryManager.HOTBAR_SIZE):
		var action_name: String = "hotbar_%d" % (i + 1)
		if event.is_action_pressed(action_name):
			InventoryManager.select_hotbar_slot(i)
			get_viewport().set_input_as_handled()
			return

	if not is_inventory_open and event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed:
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
				var prev_index: int = posmod(InventoryManager.selected_hotbar_index - 1, InventoryManager.HOTBAR_SIZE)
				InventoryManager.select_hotbar_slot(prev_index)
				get_viewport().set_input_as_handled()
			elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				var next_index: int = posmod(InventoryManager.selected_hotbar_index + 1, InventoryManager.HOTBAR_SIZE)
				InventoryManager.select_hotbar_slot(next_index)
				get_viewport().set_input_as_handled()


func _build_slot_widgets() -> void:
	_hotbar_slot_uis.clear()
	for _i: int in range(InventoryManager.HOTBAR_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		_hotbar_row.add_child(slot_ui)
		_hotbar_slot_uis.append(slot_ui)

	_main_slot_uis.clear()
	for _i: int in range(InventoryManager.MAIN_INVENTORY_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		_inventory_grid.add_child(slot_ui)
		_main_slot_uis.append(slot_ui)


func _toggle_inventory() -> void:
	is_inventory_open = not is_inventory_open
	_inventory_panel.visible = is_inventory_open
	EventBus.inventory_toggled.emit(is_inventory_open)


func _refresh_ui() -> void:
	var hotbar_slots: Array[InventorySlot] = InventoryManager.get_hotbar_slots()
	var selected_index: int = InventoryManager.selected_hotbar_index
	for i: int in range(mini(_hotbar_slot_uis.size(), hotbar_slots.size())):
		_hotbar_slot_uis[i].set_slot_data(hotbar_slots[i])
		_hotbar_slot_uis[i].set_selected(i == selected_index)

	var main_slots: Array[InventorySlot] = InventoryManager.get_main_inventory_slots()
	for i: int in range(mini(_main_slot_uis.size(), main_slots.size())):
		_main_slot_uis[i].set_slot_data(main_slots[i])
		_main_slot_uis[i].set_selected(false)
