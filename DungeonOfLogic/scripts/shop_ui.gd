extends Control

enum ActionArt { DIMMED = 1, BRIGHT = 2, CAPTION = 3 }

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const ASSET_ROOT := "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/"
const CATEGORIES := SHOP_ITEM_DATABASE.CATEGORIES
const BUY_ACTION := "Beli"
const CATEGORY_ARTWORK := {
	"Potion": ASSET_ROOT + "shop_display_item/shop_display_potion.png",
	"Weapon": ASSET_ROOT + "shop_display_item/shop_display_weapon.png",
	"Skin / Karakter": ASSET_ROOT + "shop_display_item/ahop_display_character.png"
}
var items_by_category: Dictionary = {}

var selected_category: String = "Potion"
var selected_item_id: String = ""
@onready var background: TextureRect = $ShopArtwork
@onready var action_artwork: TextureRect = $ShopArtwork/ActionArtwork
@onready var purchase_color_material: ShaderMaterial = action_artwork.material as ShaderMaterial
@onready var coin_label: Label = $CoinValueMask/CoinBalance
@onready var item_grid: Control = $ItemGrid
@onready var detail_panel: Panel = $ItemDetails
@onready var action_button: Button = $ItemDetails/DetailAction
@onready var action_caption: Label = $ItemDetails/DetailAction/ActionCaption
@onready var message_label: Label = $NoticePanel/MessageLabel
@onready var message_background: Panel = $NoticePanel
var category_buttons: Dictionary = {}
var item_card_buttons: Dictionary = {}
var item_card_highlights: Dictionary = {}
var item_card_groups: Dictionary = {}

func _ready() -> void:
	items_by_category.clear()
	for category in CATEGORIES:
		items_by_category[category] = SHOP_ITEM_DATABASE.get_category_items(category)
	_connect_interface()
	SaveManager.loadout_changed.connect(_refresh_items)
	_refresh_items()
	_refresh_coin_balance()

func _process(_delta: float) -> void:
	_refresh_coin_balance()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_menu()
		get_viewport().set_input_as_handled()

func _connect_interface() -> void:
	var category_nodes := {
		"Potion": "CategoryPotion",
		"Weapon": "CategoryWeapon",
		"Skin / Karakter": "CategoryCharacter"
	}
	for category in category_nodes:
		var button := item_grid.get_node("CategoryButtons/" + String(category_nodes[category])) as Button
		button.pressed.connect(_select_category.bind(String(category)))
		category_buttons[String(category)] = button

	var card_nodes := {
		"Potion": {"group": "PotionCards", "cards": {"small": "PotionSmall", "medium": "PotionMedium", "large": "PotionLarge"}},
		"Weapon": {
			"group": "WeaponCards",
			"cards": {
				"weapon_iron": "WeaponIron",
				"weapon_flame": "WeaponFlame",
				"weapon_frost": "WeaponFrost",
				"weapon_thunder": "WeaponThunder",
				"weapon_holy": "WeaponHoly"
			}
		},
		"Skin / Karakter": {
			"group": "CharacterCards",
			"cards": {
				"skin_knight": "SkinKnight",
				"skin_paladin": "SkinPaladin",
				"skin_dark_knight": "SkinDarkKnight",
				"skin_mage_knight": "SkinMageKnight",
				"skin_angel_knight": "SkinAngelKnight"
			}
		}
	}
	for category in card_nodes:
		var buttons: Dictionary = {}
		var highlights: Dictionary = {}
		var category_card_group: Dictionary = card_nodes[category]
		var group_name := String(category_card_group["group"])
		item_card_groups[category] = item_grid.get_node("ItemCards/" + group_name) as Control
		var category_cards: Dictionary = category_card_group["cards"]
		for item_id in category_cards:
			var button := item_grid.get_node("ItemCards/" + group_name + "/" + String(category_cards[item_id])) as Button
			button.pressed.connect(_select_item.bind(String(item_id)))
			buttons[item_id] = button
			highlights[item_id] = button.get_node("SelectionHighlight") as Panel
		item_card_buttons[category] = buttons
		item_card_highlights[category] = highlights

	($BtnClose as Button).pressed.connect(_return_to_menu)
	($BtnBack as Button).pressed.connect(_return_to_menu)
	action_button.pressed.connect(_perform_selected_item_action)

func _select_category(category: String) -> void:
	selected_category = category
	selected_item_id = ""
	_refresh_items()

func _refresh_items() -> void:
	background.texture = load(String(CATEGORY_ARTWORK[selected_category]))
	action_artwork.texture = background.texture

	var items: Array = items_by_category[selected_category]
	if selected_item_id.is_empty() or _find_item(selected_item_id).is_empty():
		selected_item_id = String(items[0]["id"])
	for category in item_card_buttons:
		var is_active_category: bool = category == selected_category
		var card_group: Control = item_card_groups[category]
		card_group.visible = is_active_category
		for item_id in item_card_buttons[category]:
			var card_button: Button = item_card_buttons[category][item_id]
			card_button.visible = true
			var selection_highlight: Panel = item_card_highlights[category][item_id]
			selection_highlight.visible = is_active_category and String(item_id) == selected_item_id
	_refresh_detail()
	_refresh_coin_balance()

func _select_item(item_id: String) -> void:
	selected_item_id = item_id
	_refresh_items()

func _find_item(item_id: String) -> Dictionary:
	for item in items_by_category[selected_category]:
		if String(item["id"]) == item_id:
			return item
	return {}

func _refresh_detail() -> void:
	var item := _find_item(selected_item_id)
	if item.is_empty():
		return

	var icon := detail_panel.get_node("SelectedItemIcon") as TextureRect
	icon.texture = _load_item_icon(item)
	detail_panel.get_node("DetailName").text = String(item["name"])
	detail_panel.get_node("DetailDescription").text = String(item["description"])
	detail_panel.get_node("DetailEffect").text = String(item["effect"])
	detail_panel.get_node("DetailStatus").text = _get_detail_state(item)
	var save_manager := get_node("/root/SaveManager")
	_refresh_detail_action(item, int(save_manager.total_coins))

func _refresh_detail_action(item: Dictionary, coins: int) -> void:
	var action_text := _get_action_text(item)
	var is_purchase := action_text == BUY_ACTION
	action_button.tooltip_text = action_text
	action_caption.visible = not is_purchase
	action_caption.text = action_text
	var art_mode := ActionArt.CAPTION
	if is_purchase:
		art_mode = ActionArt.BRIGHT if coins >= int(item["price"]) else ActionArt.DIMMED
	action_artwork.z_index = 1 if is_purchase else 0
	purchase_color_material.set_shader_parameter("action_mode", art_mode)

func _perform_selected_item_action() -> void:
	_perform_item_action(selected_item_id)

func _load_item_icon(item: Dictionary) -> Texture2D:
	return load(String(item["icon"])) as Texture2D

func _is_owned(item: Dictionary) -> bool:
	var save_manager := get_node("/root/SaveManager")
	match String(item["kind"]):
		"potion":
			return save_manager.get_shop_potion_count(String(item["id"])) > 0
		"weapon":
			return save_manager.owned_shop_weapon_ids.has(String(item["id"]))
		"skin":
			return save_manager.owned_shop_skin_ids.has(String(item["id"]))
	return false

func _get_card_state(item: Dictionary) -> String:
	var save_manager := get_node("/root/SaveManager")
	match String(item["kind"]):
		"potion":
			var count: int = save_manager.get_shop_potion_count(String(item["id"]))
			return "Dimiliki x%d" % count if count > 0 else "%d Koin" % int(item["price"])
		"weapon":
			if save_manager.equipped_shop_weapon_id == item["id"]:
				return "Digunakan" if save_manager.get_active_weapon_id() == item["id"] else "Untuk Ksatria"
			return "Dimiliki" if _is_owned(item) else "%d Koin" % int(item["price"])
		"skin":
			if save_manager.get_active_skin_id() == item["id"]:
				return "Digunakan"
			return "Dimiliki" if _is_owned(item) else "Terkunci"
	return ""

func _get_detail_state(item: Dictionary) -> String:
	var save_manager := get_node("/root/SaveManager")
	if String(item["kind"]) == "potion":
		return "Harga: %d Koin  ·  Dimiliki: %d" % [int(item["price"]), save_manager.get_shop_potion_count(String(item["id"]))]
	var status := "TERKUNCI"
	if _is_owned(item):
		status = _get_card_state(item).to_upper()
	return "%s · Harga: %d Koin" % [status, int(item["price"])]

func _get_action_text(item: Dictionary) -> String:
	var save_manager := get_node("/root/SaveManager")
	match String(item["kind"]):
		"potion":
			return BUY_ACTION
		"weapon":
			if not _is_owned(item):
				return BUY_ACTION
			if save_manager.equipped_shop_weapon_id == item["id"]:
				return "Dipakai" if save_manager.get_active_weapon_id() == item["id"] else "Untuk Ksatria"
			return "Pakai"
		"skin":
			if not _is_owned(item):
				return BUY_ACTION
			return "Digunakan" if save_manager.get_active_skin_id() == item["id"] else "Gunakan"
	return BUY_ACTION

func _perform_item_action(item_id: String) -> void:
	var item := _find_item(item_id)
	if item.is_empty():
		return
	var save_manager := get_node("/root/SaveManager")
	var success := false
	match String(item["kind"]):
		"potion":
			success = save_manager.buy_shop_potion(item_id, int(item["price"]))
			message_label.text = "Potion ditambahkan ke Inventory." if success else "Koin tidak mencukupi!"
		"weapon":
			if _is_owned(item):
				success = save_manager.equip_shop_weapon(item_id)
				if not success:
					message_label.text = "Senjata belum dimiliki."
				elif save_manager.get_active_weapon_id() == item_id:
					message_label.text = "%s siap digunakan." % item["name"]
				else:
					message_label.text = "%s dipasang untuk ksatria." % item["name"]
			else:
				success = save_manager.buy_shop_weapon(item_id, int(item["price"]))
				message_label.text = "Senjata berhasil dibeli. Pilih Pakai untuk melengkapi." if success else "Koin tidak mencukupi!"
		"skin":
			if _is_owned(item):
				success = save_manager.equip_shop_skin(item_id)
				message_label.text = "%s digunakan." % item["name"] if success else "Skin belum dimiliki."
			else:
				success = save_manager.buy_shop_skin(item_id, int(item["price"]), true)
				message_label.text = "Skin dibeli dan langsung dipakai." if success else "Koin tidak mencukupi!"
	if success:
		_refresh_items()
	_refresh_coin_balance()
	message_background.visible = true

func _refresh_coin_balance() -> void:
	if coin_label:
		var save_manager := get_node("/root/SaveManager")
		var coins: int = save_manager.total_coins
		var balance_text := str(coins)
		if coin_label.text != balance_text:
			coin_label.text = balance_text
			coin_label.add_theme_font_size_override("font_size", clampi(14 - balance_text.length(), 7, 11))
		var item := _find_item(selected_item_id)
		if not item.is_empty():
			_refresh_detail_action(item, coins)

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
