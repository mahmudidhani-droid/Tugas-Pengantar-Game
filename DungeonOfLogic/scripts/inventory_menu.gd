extends Control

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const CATEGORIES := ["Potion", "Weapon", "Skin"]

var selected_category: String = "Potion"
var selected_item: Dictionary = {}

@onready var coin_label: Label = $Header/CoinBalance
@onready var artwork_material: ShaderMaterial = $Background.material as ShaderMaterial
@onready var item_list: GridContainer = $Content/ItemPanel/Scroll/ItemList
@onready var empty_label: Label = $Content/ItemPanel/EmptyLabel
@onready var detail_icon: TextureRect = $Content/Details/ItemIcon
@onready var detail_name: Label = $Content/Details/ItemName
@onready var detail_description: Label = $Content/Details/ItemDescription
@onready var detail_stats: Label = $Content/Details/ItemStats
@onready var detail_status: Label = $Content/Details/ItemStatus

func _ready() -> void:
	$Content/Categories/Potion.pressed.connect(_select_category.bind("Potion"))
	$Content/Categories/Weapon.pressed.connect(_select_category.bind("Weapon"))
	$Content/Categories/Skin.pressed.connect(_select_category.bind("Skin"))
	$Footer/BackButton.pressed.connect(_return_to_menu)
	_refresh()
	$Content/Categories/Potion.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_menu()
		get_viewport().set_input_as_handled()

func _select_category(category: String) -> void:
	selected_category = category
	selected_item.clear()
	_refresh()

func _refresh() -> void:
	var save_manager := get_node("/root/SaveManager")
	coin_label.text = str(save_manager.total_coins)
	coin_label.add_theme_font_size_override("font_size", clampi(floori(74.0 / coin_label.text.length()), 8, 17))
	artwork_material.set_shader_parameter("active_tab", maxi(0, CATEGORIES.find(selected_category)))
	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()

	var items := _get_owned_items()
	empty_label.visible = items.is_empty()
	item_list.visible = not items.is_empty()
	for item in items:
		var card := _create_item_card(item, save_manager)
		item_list.add_child(card)

	if items.is_empty():
		selected_item.clear()
		_update_details(save_manager)
		return
	if selected_item.is_empty() or not _contains_item(items, String(selected_item.get("id", ""))):
		selected_item = items[0]
	_update_details(save_manager)

func _get_owned_items() -> Array[Dictionary]:
	var save_manager := get_node("/root/SaveManager")
	var items: Array[Dictionary] = []
	match selected_category:
		"Potion":
			for item_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
				var quantity: int = save_manager.get_shop_potion_count(String(item_id))
				if quantity > 0:
					items.append(_make_item(String(item_id), SHOP_ITEM_DATABASE.POTION_ITEMS[item_id], "shop", quantity))
			for item_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
				var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
				var quantity: int = save_manager.get_loot_item_count(String(item_id))
				if String(definition["type"]) == "potion" and quantity > 0:
					items.append(_make_item(String(item_id), definition, "loot", quantity))
		"Weapon":
			for item_id in save_manager.owned_shop_weapon_ids:
				if SHOP_ITEM_DATABASE.WEAPON_ITEMS.has(item_id):
					items.append(_make_item(String(item_id), SHOP_ITEM_DATABASE.WEAPON_ITEMS[item_id], "shop", 1))
			for item_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
				var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
				if String(definition["type"]) == "weapon" and save_manager.get_loot_item_count(String(item_id)) > 0:
					items.append(_make_item(String(item_id), definition, "loot", 1))
		"Skin":
			for item_id in save_manager.owned_shop_skin_ids:
				if SHOP_ITEM_DATABASE.CHARACTER_ITEMS.has(item_id):
					items.append(_make_item(String(item_id), SHOP_ITEM_DATABASE.CHARACTER_ITEMS[item_id], "shop", 1))
	return items

func _make_item(item_id: String, definition: Dictionary, source: String, quantity: int) -> Dictionary:
	var item := definition.duplicate(true)
	item["id"] = item_id
	item["source"] = source
	item["quantity"] = quantity
	return item

func _contains_item(items: Array[Dictionary], item_id: String) -> bool:
	for item in items:
		if String(item["id"]) == item_id:
			return true
	return false

func _create_item_card(item: Dictionary, save_manager: Node) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(76.0, 79.0)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.toggle_mode = true
	button.set_meta("item_id", String(item["id"]))
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 4.0
	content.offset_right = -4.0
	content.offset_top = 3.0
	content.offset_bottom = -3.0
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 2)
	button.add_child(content)
	var icon := TextureRect.new()
	icon.texture = load(String(item["icon"])) as Texture2D
	icon.custom_minimum_size = Vector2(37.0, 37.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	var title := Label.new()
	title.text = String(item["name"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 9)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title)
	button.pressed.connect(_select_item.bind(item.duplicate(true)))
	button.tooltip_text = String(item["name"]) + (" · Terpasang" if _is_equipped(item, save_manager) else "")
	return button

func _select_item(item: Dictionary) -> void:
	selected_item = item
	_update_details(get_node("/root/SaveManager"))

func _update_details(save_manager: Node) -> void:
	var has_item := not selected_item.is_empty()
	$Content/Details/EmptyDetail.visible = not has_item
	detail_icon.visible = has_item
	detail_name.visible = has_item
	detail_description.visible = has_item
	detail_stats.visible = has_item
	detail_status.visible = has_item
	if not has_item:
		return
	for child in item_list.get_children():
		var button := child as Button
		button.set_pressed_no_signal(button.get_meta("item_id") == selected_item["id"])
	detail_icon.texture = load(String(selected_item["icon"])) as Texture2D
	detail_name.text = String(selected_item["name"])
	detail_description.text = String(selected_item.get("description", ""))
	var kind := String(selected_item.get("type", ""))
	match kind:
		"potion":
			detail_stats.text = "Memulihkan %d HP  ·  %s" % [
				int(selected_item["heal"]),
				String(selected_item.get("rarity", "Ramuan"))
			]
			detail_status.text = "Jumlah: %d" % int(selected_item["quantity"])
		"weapon":
			detail_stats.text = "ATK +%d  ·  %s" % [int(selected_item["attack"]), String(selected_item.get("rarity", "Senjata"))]
			detail_status.text = "Terpasang" if _is_equipped(selected_item, save_manager) else "Belum terpasang"
		"skin":
			detail_stats.text = "DEF +%d" % int(selected_item["defense"])
			detail_status.text = "Terpasang" if _is_equipped(selected_item, save_manager) else "Belum terpasang"

func _is_equipped(item: Dictionary, save_manager: Node) -> bool:
	var item_id := String(item["id"])
	match String(item.get("type", "")):
		"weapon":
			return save_manager.equipped_shop_weapon_id == item_id
		"skin":
			return save_manager.equipped_shop_skin_id == item_id
	return false

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
