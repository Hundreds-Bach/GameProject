class_name InventorySlotUI
extends PanelContainer

signal slot_hovered(slot_ui: InventorySlotUI, item: ItemData)
signal slot_unhovered(slot_ui: InventorySlotUI)
signal slot_clicked(slot_index: int, button_index: int, shift_pressed: bool)

var slot_index: int = -1
var is_selected: bool = false

var _is_cursor_mode: bool = false
var _is_accent_border: bool = false
var _current_item: ItemData = null
var _normal_style: StyleBoxFlat = null
var _selected_style: StyleBoxFlat = null
var _accent_style: StyleBoxFlat = null
var _cursor_style: StyleBoxEmpty = null

@onready var _icon_rect: TextureRect = $Content/IconRect
@onready var _placeholder_rect: ColorRect = $Content/PlaceholderRect
@onready var _placeholder_accent: ColorRect = $Content/PlaceholderRect/Accent
@onready var _axe_placeholder: Control = $Content/AxePlaceholder
@onready var _pickaxe_placeholder: Control = $Content/PickaxePlaceholder
@onready var _sword_placeholder: Control = $Content/SwordPlaceholder
@onready var _stick_placeholder: Control = $Content/StickPlaceholder
@onready var _planks_placeholder: Control = $Content/PlanksPlaceholder
@onready var _table_placeholder: Control = $Content/TablePlaceholder
@onready var _core_placeholder: Control = $Content/CorePlaceholder
@onready var _quantity_label: Label = $Content/QuantityLabel


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE if _is_cursor_mode else Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_build_styles()
	_apply_selection_style()
	set_slot_data(null)


func _gui_input(event: InputEvent) -> void:
	if _is_cursor_mode or slot_index < 0:
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed and (
			mouse_event.button_index == MOUSE_BUTTON_LEFT
			or mouse_event.button_index == MOUSE_BUTTON_RIGHT
		):
			slot_clicked.emit(slot_index, mouse_event.button_index, mouse_event.shift_pressed)
			accept_event()


func set_cursor_mode(enabled: bool) -> void:
	_is_cursor_mode = enabled
	mouse_filter = Control.MOUSE_FILTER_IGNORE if enabled else Control.MOUSE_FILTER_STOP
	if is_node_ready():
		_apply_selection_style()


func get_current_item() -> ItemData:
	return _current_item


func set_slot_data(slot: InventorySlot) -> void:
	if not is_node_ready():
		return

	if slot == null or slot.is_empty():
		var had_item: bool = _current_item != null
		_current_item = null
		_hide_all_item_visuals()
		_quantity_label.text = ""
		_quantity_label.visible = false
		if had_item and not _is_cursor_mode:
			slot_unhovered.emit(self)
		return

	var item: ItemData = slot.item
	_current_item = item
	_hide_all_item_visuals()

	if item.icon != null:
		_icon_rect.texture = item.icon
		_icon_rect.visible = true
	elif item.id == "stone_axe" or item.tool_category == ItemData.ToolCategory.AXE:
		_axe_placeholder.visible = true
	elif item.id == "stone_pickaxe" or item.tool_category == ItemData.ToolCategory.PICKAXE:
		_pickaxe_placeholder.visible = true
	elif item.id == "stone_sword" or item.item_type == ItemData.ItemType.WEAPON:
		_sword_placeholder.visible = true
	elif item.id == "wooden_stick":
		_stick_placeholder.visible = true
	elif item.id == "ancient_planks":
		_planks_placeholder.visible = true
	elif item.id == "crafting_table":
		_table_placeholder.visible = true
	elif item.id == "ancient_core":
		_core_placeholder.visible = true
	else:
		var base_color: Color = _get_placeholder_color(item)
		_placeholder_rect.color = base_color
		_placeholder_accent.color = base_color.lightened(0.22)
		_placeholder_rect.visible = true

	if slot.quantity > 1:
		_quantity_label.text = str(slot.quantity)
		_quantity_label.visible = true
	else:
		_quantity_label.text = ""
		_quantity_label.visible = false


func set_selected(selected: bool) -> void:
	is_selected = selected
	if is_node_ready():
		_apply_selection_style()


func set_accent_border(enabled: bool) -> void:
	_is_accent_border = enabled
	if is_node_ready():
		_apply_selection_style()


func _hide_all_item_visuals() -> void:
	_icon_rect.texture = null
	_icon_rect.visible = false
	_placeholder_rect.visible = false
	_axe_placeholder.visible = false
	_pickaxe_placeholder.visible = false
	_sword_placeholder.visible = false
	_stick_placeholder.visible = false
	_planks_placeholder.visible = false
	_table_placeholder.visible = false
	_core_placeholder.visible = false


func _on_mouse_entered() -> void:
	if not _is_cursor_mode and _current_item != null:
		slot_hovered.emit(self, _current_item)


func _on_mouse_exited() -> void:
	if not _is_cursor_mode:
		slot_unhovered.emit(self)


func _build_styles() -> void:
	_normal_style = StyleBoxFlat.new()
	_normal_style.bg_color = Color(0.14, 0.13, 0.12, 0.92)
	_normal_style.border_color = Color(0.38, 0.35, 0.31, 1.0)
	_normal_style.set_border_width_all(1)

	_selected_style = StyleBoxFlat.new()
	_selected_style.bg_color = Color(0.22, 0.20, 0.16, 0.96)
	_selected_style.border_color = Color(0.95, 0.78, 0.28, 1.0)
	_selected_style.set_border_width_all(1)

	_accent_style = StyleBoxFlat.new()
	_accent_style.bg_color = Color(0.17, 0.16, 0.13, 0.95)
	_accent_style.border_color = Color(0.78, 0.65, 0.36, 1.0)
	_accent_style.set_border_width_all(1)

	_cursor_style = StyleBoxEmpty.new()


func _apply_selection_style() -> void:
	if _normal_style == null or _selected_style == null or _accent_style == null or _cursor_style == null:
		_build_styles()
	if _is_cursor_mode:
		add_theme_stylebox_override("panel", _cursor_style)
	elif is_selected:
		add_theme_stylebox_override("panel", _selected_style)
	elif _is_accent_border:
		add_theme_stylebox_override("panel", _accent_style)
	else:
		add_theme_stylebox_override("panel", _normal_style)


func _get_placeholder_color(item: ItemData) -> Color:
	match item.id:
		"wood":
			return Color(0.58, 0.36, 0.18, 1.0)
		"stone":
			return Color(0.60, 0.64, 0.68, 1.0)
		"stone_axe":
			return Color(0.70, 0.74, 0.78, 1.0)
		"raw_wool":
			return Color(0.92, 0.90, 0.84, 1.0)
		"raw_leather":
			return Color(0.68, 0.44, 0.24, 1.0)
		"wolf_fang":
			return Color(0.95, 0.93, 0.85, 1.0)

	match item.item_type:
		ItemData.ItemType.TOOL:
			return Color(0.38, 0.50, 0.62, 1.0)
		ItemData.ItemType.WEAPON:
			return Color(0.68, 0.30, 0.26, 1.0)
		ItemData.ItemType.CONSUMABLE:
			return Color(0.30, 0.60, 0.36, 1.0)
		ItemData.ItemType.PLACEABLE:
			return Color(0.66, 0.52, 0.26, 1.0)
		_:
			var hash_val: int = absi(item.id.hash())
			var hue: float = float(hash_val % 100) / 100.0
			return Color.from_hsv(hue, 0.40, 0.58, 1.0)
