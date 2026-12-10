extends Control

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")

@export var item_card_style: StyleBox
@export var selected_item_card_style: StyleBox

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
	coin_label.text = str(int(save_manager.total_coins))
	coin_label.add_theme_font_size_override("font_size", clampi(floori(74.0 / coin_label.text.length()), 8, 17))
	var active_tab := -1
	match selected_category:
		"Potion":
			active_tab = 0
		"Weapon":
			active_tab = 1
		"Skin":
			active_tab = 2
	artwork_material.set_shader_parameter("active_tab", active_tab)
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
	var preferred_id := String(selected_item.get("id", ""))
	selected_item = items[0]
	for item in items:
		if String(item["id"]) == preferred_id:
			selected_item = item
			break
		if _is_equipped(item, save_manager):
			selected_item = item
	_update_card_selection()
	_update_details(save_manager)

func _get_owned_items() -> Array[Dictionary]:
	var save_manager := get_node("/root/SaveManager")
	if selected_category != "Potion":
		return save_manager.get_owned_equipment(selected_category.to_lower())

	var items: Array[Dictionary] = []
	for item_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
		var quantity: int = save_manager.get_shop_potion_count(String(item_id))
		if quantity > 0:
			_append_potion_item(items, String(item_id), SHOP_ITEM_DATABASE.POTION_ITEMS[item_id], "shop", quantity)
	for item_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
		var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
		var quantity: int = save_manager.get_loot_item_count(String(item_id))
		if String(definition["type"]) == "potion" and quantity > 0:
			_append_potion_item(items, String(item_id), definition, "loot", quantity)
	return items

func _append_potion_item(items: Array[Dictionary], item_id: String, definition: Dictionary, source: String, quantity: int) -> void:
	var item := _make_item(item_id, definition, source, quantity)
	var shop_definition := SHOP_ITEM_DATABASE.get_potion_definition_for_heal(int(definition["heal"]))
	if not shop_definition.is_empty():
		item["id"] = String(shop_definition["id"])
		item["name"] = String(shop_definition["name"])
		item["icon"] = String(shop_definition["icon"])
		item["description"] = String(shop_definition["description"])
	var source_counts: Dictionary = item.get("source_counts", {})
	source_counts[source + ":" + item_id] = quantity
	item["source_counts"] = source_counts

	for index in range(items.size()):
		var existing: Dictionary = items[index]
		if String(existing.get("type", "")) != "potion" or int(existing.get("heal", -1)) != int(definition["heal"]):
			continue
		existing["quantity"] = int(existing["quantity"]) + quantity
		var existing_source_counts: Dictionary = existing.get("source_counts", {})
		existing_source_counts[source + ":" + item_id] = quantity
		existing["source_counts"] = existing_source_counts
		items[index] = existing
		return
	items.append(item)

func _make_item(item_id: String, definition: Dictionary, source: String, quantity: int) -> Dictionary:
	var item := definition.duplicate(true)
	item["id"] = item_id
	item["source"] = source
	item["quantity"] = quantity
	return item

func _create_item_card(item: Dictionary, save_manager: Node) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(76.0, 88.0)
	button.toggle_mode = true
	button.set_meta("item_id", String(item["id"]))
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if item_card_style:
		button.add_theme_stylebox_override("normal", item_card_style)
		button.add_theme_stylebox_override("hover", item_card_style)
		button.add_theme_stylebox_override("focus", item_card_style)
	if selected_item_card_style:
		button.add_theme_stylebox_override("pressed", selected_item_card_style)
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
	icon.custom_minimum_size = Vector2(32.0, 32.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	var title := Label.new()
	title.text = String(item["name"])
	title.custom_minimum_size = Vector2(0.0, 22.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title)
	if String(item.get("type", "")) == "potion":
		var count_label := Label.new()
		count_label.text = "Jumlah: %d" % int(item["quantity"])
		count_label.custom_minimum_size = Vector2(0.0, 10.0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_label.add_theme_font_size_override("font_size", 8)
		count_label.add_theme_color_override("font_color", Color(0.53, 0.9, 1.0))
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(count_label)
	button.pressed.connect(_select_item.bind(item.duplicate(true)))
	button.tooltip_text = String(item["name"]) + (" · " + _equipment_status(item, save_manager) if _is_equipped(item, save_manager) else "")
	return button

func _select_item(item: Dictionary) -> void:
	selected_item = item
	_update_card_selection()
	_update_details(get_node("/root/SaveManager"))

func _update_card_selection() -> void:
	var selected_id := String(selected_item.get("id", ""))
	for child in item_list.get_children():
		var card := child as Button
		card.set_pressed_no_signal(String(card.get_meta("item_id", "")) == selected_id)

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
		"weapon", "skin":
			detail_stats.text = SHOP_ITEM_DATABASE.get_equipment_stats(selected_item)
			detail_status.text = _equipment_status(selected_item, save_manager)

func _equipment_status(item: Dictionary, save_manager: Node) -> String:
	if not _is_equipped(item, save_manager):
		return "Belum terpasang"
	if item["type"] == "weapon" and PLAYABLE_HERO_DATABASE.has_hero(String(save_manager.selected_playable_hero_id)):
		return "Terpasang untuk ksatria"
	return "Terpasang"

func _is_equipped(item: Dictionary, save_manager: Node) -> bool:
	var item_id := String(item["id"])
	match String(item.get("type", "")):
		"weapon":
			return save_manager.equipped_shop_weapon_id == item_id
		"skin":
			return save_manager.get_active_skin_id() == item_id
	return false

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
