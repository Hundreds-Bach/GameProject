class_name HUD
extends CanvasLayer

const SLOT_SCENE: PackedScene = preload("res://ui/inventory_slot_ui.tscn")
const TOOLTIP_MARGIN: float = 4.0
const SELECTION_HOLD_DURATION: float = 1.5
const SELECTION_FADE_DURATION: float = 0.4

var is_inventory_open: bool = false

var _hotbar_slot_uis: Array[InventorySlotUI] = []
var _main_slot_uis: Array[InventorySlotUI] = []
var _hovered_slot_ui: InventorySlotUI = null
var _selection_fade_tween: Tween = null

@onready var _hotbar_row: HBoxContainer = $Root/HotbarPanel/HotbarMargin/HotbarRow
@onready var _selected_item_label: Label = $Root/SelectedItemLabel
@onready var _inventory_panel: PanelContainer = $Root/InventoryPanel
@onready var _inventory_grid: GridContainer = $Root/InventoryPanel/InventoryMargin/InventoryVBox/InventoryGrid
@onready var _tooltip_panel: PanelContainer = $Root/TooltipPanel
@onready var _tooltip_label: Label = $Root/TooltipPanel/TooltipMargin/TooltipLabel


func _ready() -> void:
	_build_slot_widgets()
	is_inventory_open = false
	_inventory_panel.visible = false
	_hide_tooltip()
	_hide_selected_item_label()
	EventBus.inventory_updated.connect(_refresh_ui)
	EventBus.hotbar_selection_changed.connect(_on_hotbar_selection_changed)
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
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		_hotbar_row.add_child(slot_ui)
		_hotbar_slot_uis.append(slot_ui)

	_main_slot_uis.clear()
	for _i: int in range(InventoryManager.MAIN_INVENTORY_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		_inventory_grid.add_child(slot_ui)
		_main_slot_uis.append(slot_ui)


func _toggle_inventory() -> void:
	is_inventory_open = not is_inventory_open
	_inventory_panel.visible = is_inventory_open
	if not is_inventory_open:
		_hide_tooltip()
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

	if _hovered_slot_ui != null:
		var current_item: ItemData = _hovered_slot_ui.get_current_item()
		if current_item == null:
			_hide_tooltip()
		else:
			_show_tooltip_for_slot(_hovered_slot_ui, current_item)


func _on_slot_hovered(slot_ui: InventorySlotUI, item: ItemData) -> void:
	if item == null:
		_hide_tooltip()
		return
	_hovered_slot_ui = slot_ui
	_show_tooltip_for_slot(slot_ui, item)


func _on_slot_unhovered(slot_ui: InventorySlotUI) -> void:
	if _hovered_slot_ui == slot_ui:
		_hide_tooltip()


func _show_tooltip_for_slot(slot_ui: InventorySlotUI, item: ItemData) -> void:
	var label_text: String = item.display_name if not item.display_name.is_empty() else item.id
	_tooltip_label.text = label_text
	_tooltip_panel.visible = true
	_tooltip_panel.size = Vector2.ZERO

	var tip_size: Vector2 = _tooltip_panel.get_combined_minimum_size()
	var slot_rect: Rect2 = slot_ui.get_global_rect()
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	var pos_x: float = slot_rect.position.x + (slot_rect.size.x - tip_size.x) * 0.5
	var pos_y: float = slot_rect.position.y - tip_size.y - TOOLTIP_MARGIN

	pos_x = clampf(pos_x, TOOLTIP_MARGIN, maxf(TOOLTIP_MARGIN, viewport_size.x - tip_size.x - TOOLTIP_MARGIN))
	pos_y = clampf(pos_y, TOOLTIP_MARGIN, maxf(TOOLTIP_MARGIN, viewport_size.y - tip_size.y - TOOLTIP_MARGIN))

	_tooltip_panel.global_position = Vector2(roundf(pos_x), roundf(pos_y))


func _hide_tooltip() -> void:
	_hovered_slot_ui = null
	if _tooltip_panel != null:
		_tooltip_panel.visible = false


func _on_hotbar_selection_changed(_index: int, item_data: Resource) -> void:
	if _selection_fade_tween != null and _selection_fade_tween.is_valid():
		_selection_fade_tween.kill()

	if item_data is ItemData:
		var item: ItemData = item_data as ItemData
		var label_text: String = item.display_name if not item.display_name.is_empty() else item.id
		_selected_item_label.text = label_text
		_selected_item_label.modulate.a = 1.0
		_selected_item_label.visible = true

		_selection_fade_tween = create_tween()
		_selection_fade_tween.tween_interval(SELECTION_HOLD_DURATION)
		_selection_fade_tween.tween_property(_selected_item_label, "modulate:a", 0.0, SELECTION_FADE_DURATION)
		_selection_fade_tween.tween_callback(_hide_selected_item_label)
	else:
		_hide_selected_item_label()


func _hide_selected_item_label() -> void:
	if _selected_item_label != null:
		_selected_item_label.visible = false
		_selected_item_label.text = ""
		_selected_item_label.modulate.a = 0.0
