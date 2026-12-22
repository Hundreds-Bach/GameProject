class_name HUD
extends CanvasLayer

const SLOT_SCENE: PackedScene = preload("res://ui/inventory_slot_ui.tscn")
const TOOLTIP_MARGIN: float = 4.0
const SELECTION_HOLD_DURATION: float = 1.5
const SELECTION_FADE_DURATION: float = 0.4

var is_inventory_open: bool = false
var is_crafting_table_open: bool = false

var _hotbar_slot_uis: Array[InventorySlotUI] = []
var _main_slot_uis: Array[InventorySlotUI] = []
var _crafting_2x2_slot_uis: Array[InventorySlotUI] = []
var _crafting_3x3_slot_uis: Array[InventorySlotUI] = []
var _table_main_slot_uis: Array[InventorySlotUI] = []
var _hovered_slot_ui: InventorySlotUI = null
var _selection_fade_tween: Tween = null

@onready var _hotbar_row: HBoxContainer = $Root/HotbarPanel/HotbarMargin/HotbarRow
@onready var _health_fill: ColorRect = $Root/PlayerHealthPanel/HealthMargin/BarTrack/Fill
@onready var _health_label: Label = $Root/PlayerHealthPanel/HealthMargin/BarTrack/HealthLabel
@onready var _selected_item_label: Label = $Root/SelectedItemLabel
@onready var _inventory_panel: PanelContainer = $Root/InventoryPanel
@onready var _crafting_grid_2x2: GridContainer = $Root/InventoryPanel/InventoryMargin/InventoryVBox/CraftingSection/CraftingRow/CraftingGrid2x2
@onready var _crafting_output_slot_ui: InventorySlotUI = $Root/InventoryPanel/InventoryMargin/InventoryVBox/CraftingSection/CraftingRow/CraftingOutputCenter/CraftingOutputSlot
@onready var _inventory_grid: GridContainer = $Root/InventoryPanel/InventoryMargin/InventoryVBox/InventoryGrid
@onready var _crafting_table_panel: PanelContainer = $Root/CraftingTablePanel
@onready var _crafting_grid_3x3: GridContainer = $Root/CraftingTablePanel/TableMargin/TableVBox/Crafting3x3Row/CraftingGrid3x3
@onready var _crafting_output_slot_3x3_ui: InventorySlotUI = $Root/CraftingTablePanel/TableMargin/TableVBox/Crafting3x3Row/OutputCenter3x3/CraftingOutputSlot3x3
@onready var _table_inventory_grid: GridContainer = $Root/CraftingTablePanel/TableMargin/TableVBox/TableInventoryGrid
@onready var _tooltip_panel: PanelContainer = $Root/TooltipPanel
@onready var _tooltip_label: Label = $Root/TooltipPanel/TooltipMargin/TooltipLabel
@onready var _held_item_cursor: InventorySlotUI = $Root/HeldItemCursor


func _ready() -> void:
	_build_slot_widgets()
	_held_item_cursor.set_cursor_mode(true)
	_held_item_cursor.visible = false
	is_inventory_open = false
	is_crafting_table_open = false
	_inventory_panel.visible = false
	_crafting_table_panel.visible = false
	_hide_tooltip()
	_hide_selected_item_label()
	EventBus.inventory_updated.connect(_refresh_ui)
	EventBus.held_slot_changed.connect(_refresh_held_cursor)
	EventBus.hotbar_selection_changed.connect(_on_hotbar_selection_changed)
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.crafting_table_opened.connect(_on_crafting_table_opened)
	EventBus.crafting_table_closed.connect(_on_crafting_table_closed)
	_refresh_ui()
	_refresh_held_cursor()


func _process(_delta: float) -> void:
	if _held_item_cursor.visible:
		_update_held_cursor_position()


func _input(event: InputEvent) -> void:
	if is_crafting_table_open and (event.is_action_pressed("toggle_inventory") or event.is_action_pressed("ui_cancel")):
		InventoryManager.close_crafting_table()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return

	if is_inventory_open and event.is_action_pressed("ui_cancel"):
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return

	for i: int in range(InventoryManager.HOTBAR_SIZE):
		var action_name: String = "hotbar_%d" % (i + 1)
		if event.is_action_pressed(action_name):
			InventoryManager.select_hotbar_slot(i)
			get_viewport().set_input_as_handled()
			return

	if not InventoryManager.is_any_ui_open() and event is InputEventMouseButton:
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
	for i: int in range(InventoryManager.HOTBAR_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_index = i
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		slot_ui.slot_clicked.connect(_on_slot_clicked)
		_hotbar_row.add_child(slot_ui)
		_hotbar_slot_uis.append(slot_ui)

	_main_slot_uis.clear()
	for i: int in range(InventoryManager.MAIN_INVENTORY_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_index = InventoryManager.HOTBAR_SIZE + i
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		slot_ui.slot_clicked.connect(_on_slot_clicked)
		_inventory_grid.add_child(slot_ui)
		_main_slot_uis.append(slot_ui)

	_crafting_2x2_slot_uis.clear()
	for i: int in range(InventoryManager.CRAFTING_2X2_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_index = i
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		slot_ui.slot_clicked.connect(_on_crafting_2x2_slot_clicked)
		_crafting_grid_2x2.add_child(slot_ui)
		_crafting_2x2_slot_uis.append(slot_ui)

	_crafting_output_slot_ui.slot_index = 0
	_crafting_output_slot_ui.set_accent_border(true)
	_crafting_output_slot_ui.slot_hovered.connect(_on_slot_hovered)
	_crafting_output_slot_ui.slot_unhovered.connect(_on_slot_unhovered)
	_crafting_output_slot_ui.slot_clicked.connect(_on_crafting_2x2_output_clicked)

	_crafting_3x3_slot_uis.clear()
	for i: int in range(InventoryManager.CRAFTING_3X3_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_index = i
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		slot_ui.slot_clicked.connect(_on_crafting_3x3_slot_clicked)
		_crafting_grid_3x3.add_child(slot_ui)
		_crafting_3x3_slot_uis.append(slot_ui)

	_crafting_output_slot_3x3_ui.slot_index = 0
	_crafting_output_slot_3x3_ui.set_accent_border(true)
	_crafting_output_slot_3x3_ui.slot_hovered.connect(_on_slot_hovered)
	_crafting_output_slot_3x3_ui.slot_unhovered.connect(_on_slot_unhovered)
	_crafting_output_slot_3x3_ui.slot_clicked.connect(_on_crafting_3x3_output_clicked)

	_table_main_slot_uis.clear()
	for i: int in range(InventoryManager.MAIN_INVENTORY_SIZE):
		var slot_ui: InventorySlotUI = SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.slot_index = InventoryManager.HOTBAR_SIZE + i
		slot_ui.slot_hovered.connect(_on_slot_hovered)
		slot_ui.slot_unhovered.connect(_on_slot_unhovered)
		slot_ui.slot_clicked.connect(_on_slot_clicked)
		_table_inventory_grid.add_child(slot_ui)
		_table_main_slot_uis.append(slot_ui)


func _toggle_inventory() -> void:
	is_inventory_open = not is_inventory_open
	InventoryManager.set_inventory_open(is_inventory_open)
	_inventory_panel.visible = is_inventory_open
	if not is_inventory_open:
		InventoryManager.return_held_item()
		InventoryManager.clear_crafting_2x2_to_inventory()
		_hide_tooltip()
	EventBus.inventory_toggled.emit(is_inventory_open)


func _on_crafting_table_opened(_station: Node2D) -> void:
	InventoryManager.open_crafting_table()
	is_inventory_open = false
	_inventory_panel.visible = false
	is_crafting_table_open = true
	_crafting_table_panel.visible = true
	_hide_tooltip()
	_refresh_ui()


func _on_crafting_table_closed() -> void:
	is_crafting_table_open = false
	_crafting_table_panel.visible = false
	_hide_tooltip()
	_refresh_ui()
	_refresh_held_cursor()


func _on_crafting_2x2_slot_clicked(grid_index: int, button_index: int, shift_pressed: bool) -> void:
	if not is_inventory_open:
		return
	if button_index == MOUSE_BUTTON_LEFT:
		if shift_pressed:
			InventoryManager.quick_transfer_crafting_2x2_slot(grid_index)
		else:
			InventoryManager.left_click_crafting_2x2_slot(grid_index)
	elif button_index == MOUSE_BUTTON_RIGHT:
		InventoryManager.right_click_crafting_2x2_slot(grid_index)


func _on_crafting_2x2_output_clicked(_slot_index: int, button_index: int, shift_pressed: bool) -> void:
	if not is_inventory_open:
		return
	if button_index == MOUSE_BUTTON_LEFT:
		InventoryManager.click_crafting_2x2_output(shift_pressed)


func _on_crafting_3x3_slot_clicked(grid_index: int, button_index: int, shift_pressed: bool) -> void:
	if not is_crafting_table_open:
		return
	if button_index == MOUSE_BUTTON_LEFT:
		if shift_pressed:
			InventoryManager.quick_transfer_crafting_3x3_slot(grid_index)
		else:
			InventoryManager.left_click_crafting_3x3_slot(grid_index)
	elif button_index == MOUSE_BUTTON_RIGHT:
		InventoryManager.right_click_crafting_3x3_slot(grid_index)


func _on_crafting_3x3_output_clicked(_slot_index: int, button_index: int, shift_pressed: bool) -> void:
	if not is_crafting_table_open:
		return
	if button_index == MOUSE_BUTTON_LEFT:
		InventoryManager.click_crafting_3x3_output(shift_pressed)


func _on_slot_clicked(slot_index: int, button_index: int, shift_pressed: bool) -> void:
	if InventoryManager.is_any_ui_open():
		if button_index == MOUSE_BUTTON_LEFT:
			if shift_pressed:
				InventoryManager.quick_transfer_slot(slot_index)
			else:
				InventoryManager.left_click_slot(slot_index)
		elif button_index == MOUSE_BUTTON_RIGHT:
			InventoryManager.right_click_slot(slot_index)
	else:
		if button_index == MOUSE_BUTTON_LEFT and slot_index >= 0 and slot_index < InventoryManager.HOTBAR_SIZE:
			InventoryManager.select_hotbar_slot(slot_index)
			get_viewport().set_input_as_handled()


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
	for i: int in range(mini(_table_main_slot_uis.size(), main_slots.size())):
		_table_main_slot_uis[i].set_slot_data(main_slots[i])
		_table_main_slot_uis[i].set_selected(false)

	var crafting_2x2_slots: Array[InventorySlot] = InventoryManager.get_crafting_2x2_slots()
	for i: int in range(mini(_crafting_2x2_slot_uis.size(), crafting_2x2_slots.size())):
		_crafting_2x2_slot_uis[i].set_slot_data(crafting_2x2_slots[i])
		_crafting_2x2_slot_uis[i].set_selected(false)
	_crafting_output_slot_ui.set_slot_data(InventoryManager.crafting_output_2x2)
	_crafting_output_slot_ui.set_selected(false)

	var crafting_3x3_slots: Array[InventorySlot] = InventoryManager.get_crafting_3x3_slots()
	for i: int in range(mini(_crafting_3x3_slot_uis.size(), crafting_3x3_slots.size())):
		_crafting_3x3_slot_uis[i].set_slot_data(crafting_3x3_slots[i])
		_crafting_3x3_slot_uis[i].set_selected(false)
	_crafting_output_slot_3x3_ui.set_slot_data(InventoryManager.crafting_output_3x3)
	_crafting_output_slot_3x3_ui.set_selected(false)

	if not InventoryManager.held_slot.is_empty():
		_hide_tooltip()
	elif _hovered_slot_ui != null:
		var current_item: ItemData = _hovered_slot_ui.get_current_item()
		if current_item == null:
			_hide_tooltip()
		else:
			_show_tooltip_for_slot(_hovered_slot_ui, current_item)


func _refresh_held_cursor() -> void:
	var held: InventorySlot = InventoryManager.held_slot
	if held == null or held.is_empty():
		_held_item_cursor.set_slot_data(null)
		_held_item_cursor.visible = false
		if _hovered_slot_ui != null:
			var hovered_item: ItemData = _hovered_slot_ui.get_current_item()
			if hovered_item != null:
				_show_tooltip_for_slot(_hovered_slot_ui, hovered_item)
	else:
		_held_item_cursor.set_slot_data(held)
		_held_item_cursor.visible = true
		_update_held_cursor_position()
		_hide_tooltip()


func _update_held_cursor_position() -> void:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var cursor_size: Vector2 = _held_item_cursor.size
	_held_item_cursor.global_position = Vector2(
		roundf(mouse_pos.x - cursor_size.x * 0.5),
		roundf(mouse_pos.y - cursor_size.y * 0.5)
	)


func _on_slot_hovered(slot_ui: InventorySlotUI, item: ItemData) -> void:
	_hovered_slot_ui = slot_ui
	if not InventoryManager.held_slot.is_empty() or item == null:
		_hide_tooltip()
		return
	_show_tooltip_for_slot(slot_ui, item)


func _on_slot_unhovered(slot_ui: InventorySlotUI) -> void:
	if _hovered_slot_ui == slot_ui:
		_hovered_slot_ui = null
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


func _on_player_health_changed(current: int, max_health: int) -> void:
	if _health_fill == null or _health_label == null:
		return
	var safe_max: int = maxi(1, max_health)
	var clamped_current: int = clampi(current, 0, safe_max)
	var ratio: float = clampf(float(clamped_current) / float(safe_max), 0.0, 1.0)
	_health_fill.anchor_right = ratio
	_health_label.text = "%d/%d" % [clamped_current, safe_max]
