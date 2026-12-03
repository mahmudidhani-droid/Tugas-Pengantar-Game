extends Node

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const INVENTORY_MENU_SCENE: PackedScene = preload("res://scenes/inventory_menu.tscn")
const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/inventory_ui.tscn")
const HERO_MENU_SCENE: PackedScene = preload("res://scenes/hero_menu.tscn")
const MAIN_MENU_SCENE: PackedScene = preload("res://scenes/main_menu.tscn")
const TEST_SAVE_PATH := "user://inventory_hero_menu_smoke_save.json"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager: Node = get_tree().root.get_node("SaveManager")
	save_manager.save_path_override = TEST_SAVE_PATH
	var legacy_file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if legacy_file == null:
		_fail("Could not create temporary legacy save")
		return
	legacy_file.store_string(JSON.stringify({
		"version": 1,
		"highest_unlocked_index": 0,
		"total_coins": 120,
		"shop_potion_counts": {},
		"owned_shop_weapon_ids": [],
		"owned_shop_equipment_ids": ["iron_armor", "shield", "golden_armor"],
		"owned_shop_skin_ids": ["knight", "skin_dark_knight"],
		"equipped_shop_weapon_id": "",
		"equipped_shop_equipment_id": "iron_armor",
		"equipped_shop_skin_id": "knight"
	}))
	legacy_file.close()
	save_manager.load_progress()
	if not save_manager.loot_item_counts.is_empty() or save_manager.total_coins != 120:
		_fail("Legacy save without loot_item_counts did not load compatibly")
		return
	if save_manager.owned_shop_skin_ids != ["skin_knight", "skin_dark_knight", "skin_paladin", "skin_angel_knight"] or save_manager.equipped_shop_skin_id != "skin_paladin":
		_fail("Legacy armor ownership and selection did not migrate to skins")
		return

	if not save_manager.buy_shop_potion("small", 30) or not save_manager.buy_shop_weapon("weapon_iron", 30):
		_fail("Could not buy test Shop items")
		return
	if not save_manager.buy_shop_skin("skin_mage_knight", 50):
		_fail("Could not buy test Skin")
		return

	var player: Player = load("res://scenes/player.tscn").instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	if player.defense_bonus != 10 or player.inventory.has("Iron Armor"):
		_fail("Player did not receive the migrated skin's defense")
		return
	var loot_weapon: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS["loot_algorithm_sword"].duplicate(true)
	loot_weapon["kind"] = LOOT_TABLE.ItemKind.EQUIPMENT
	loot_weapon["loot_id"] = "loot_algorithm_sword"
	loot_weapon["icon"] = load(String(loot_weapon["icon"]))
	var loot_potion: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS["loot_small_potion"].duplicate(true)
	loot_potion["kind"] = LOOT_TABLE.ItemKind.CONSUMABLE
	loot_potion["loot_id"] = "loot_small_potion"
	loot_potion["icon"] = load(String(loot_potion["icon"]))
	player.collect_loot([loot_weapon, loot_potion, loot_potion])
	if save_manager.get_loot_item_count("loot_algorithm_sword") != 1:
		_fail("Loot weapon was not persisted exactly once")
		return
	if save_manager.get_loot_item_count("loot_small_potion") != 2:
		_fail("Duplicate loot potions did not accumulate")
		return
	if save_manager.equipped_shop_weapon_id != "loot_algorithm_sword":
		_fail("First loot weapon was not automatically equipped")
		return

	Player.reset_progress()
	save_manager.load_progress()
	player._apply_saved_shop_items(save_manager)
	if not player.inventory.has("Iron Sword") or not player.inventory.has("Small Potion"):
		_fail("Purchased Shop items were not rebuilt into Player inventory")
		return
	if not player.inventory.has("Pedang Algoritma") or player.inventory["Ramuan Kecil"]["quantity"] != 2:
		_fail("Persisted loot was not rebuilt into Player inventory")
		return
	if player.equipped_weapon != "Pedang Algoritma":
		_fail("Saved loot weapon selection was not read by Player")
		return

	var inventory_menu: Control = INVENTORY_MENU_SCENE.instantiate()
	get_tree().root.add_child(inventory_menu)
	await get_tree().process_frame
	var inventory_items: GridContainer = inventory_menu.get_node("Content/ItemPanel/Scroll/ItemList")
	if inventory_items.get_child_count() != 2:
		_fail("Inventory screen did not show both purchased and loot potions")
		return
	(inventory_items.get_child(0) as Button).pressed.emit()
	if not inventory_menu.get_node("Content/Details/ItemName").visible:
		_fail("Selecting an Inventory item did not show its details")
		return
	if inventory_menu.has_node("Content/Details/UseButton"):
		_fail("Main-menu Inventory must not expose an in-level potion-use action")
		return
	if inventory_menu.get_node("Content/Categories").get_child_count() != 3 or inventory_menu.has_node("Content/Categories/Armor"):
		_fail("Inventory should only contain Potion, Weapon and Skin categories")
		return
	var weapon_tab := inventory_menu.get_node("Content/Categories/Weapon") as Button
	if weapon_tab.focus_neighbor_bottom != NodePath("../Skin"):
		_fail("Inventory focus did not move directly from Weapon to Skin")
		return
	inventory_menu.get_node("Content/Categories/Skin").pressed.emit()
	await get_tree().process_frame
	if inventory_items.get_child_count() != 5:
		_fail("Inventory did not show the owned skins")
		return
	for card in inventory_items.get_children():
		if card.tooltip_text.begins_with("Paladin Skin"):
			card.pressed.emit()
			break
	if inventory_menu.get_node("Content/Details/ItemStats").text != "DEF +10" or inventory_menu.get_node("Content/Details/ItemStatus").text != "Terpasang":
		_fail("Inventory did not show the equipped skin's defense and status")
		return
	if not _is_connected_to(inventory_menu.get_node("Footer/BackButton") as Button, "_return_to_menu"):
		_fail("Inventory return button is not connected")
		return
	inventory_menu.queue_free()

	var hero_menu: Control = HERO_MENU_SCENE.instantiate()
	get_tree().root.add_child(hero_menu)
	await get_tree().process_frame
	if not _is_connected_to(hero_menu.get_node("Footer/BackButton") as Button, "_return_to_menu"):
		_fail("Hero return button is not connected")
		return
	if hero_menu.has_node("Slots/ArmorSlot") or hero_menu.has_node("Slots/CurrentArmor"):
		_fail("Hero screen still shows an armor slot")
		return
	var hero_stats := hero_menu.get_node("Stats/TotalStats") as Label
	if not hero_stats.text.ends_with("DEF 10"):
		_fail("Hero stats did not show the equipped skin's defense")
		return

	var candidate_list: VBoxContainer = hero_menu.get_node("Choices/Scroll/CandidateList")
	hero_menu.get_node("Slots/WeaponSlot").pressed.emit()
	await get_tree().process_frame
	if candidate_list.get_child_count() != 2:
		_fail("Hero screen did not offer owned Shop and loot weapons")
		return
	var hero_weapon_candidate: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS["weapon_iron"].duplicate(true)
	hero_weapon_candidate["id"] = "weapon_iron"
	hero_menu._select_candidate(hero_weapon_candidate)
	hero_menu.get_node("ChoiceDetails/ApplyButton").pressed.emit()
	await get_tree().process_frame
	if save_manager.equipped_shop_weapon_id != "weapon_iron":
		_fail("Hero screen could not equip the owned Shop weapon")
		return
	player._apply_saved_shop_items(save_manager)
	if player.equipped_weapon != "Iron Sword":
		_fail("Player did not read the weapon selected in Hero")
		return

	hero_menu.get_node("Slots/SkinSlot").pressed.emit()
	await get_tree().process_frame
	for candidate in candidate_list.get_children():
		if candidate.text == "Mage Knight Skin":
			candidate.pressed.emit()
			break
	if hero_menu.get_node("ChoiceDetails/ItemStats").text != "DEF +20":
		_fail("Hero did not show the selected skin's defense")
		return
	var apply_button := hero_menu.get_node("ChoiceDetails/ApplyButton") as Button
	apply_button.pressed.emit()
	await get_tree().process_frame
	save_manager.load_progress()
	player._apply_saved_shop_items(save_manager)
	var mage_skin_icon := String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_mage_knight"]["icon"])
	if save_manager.equipped_shop_skin_id != "skin_mage_knight" or player.sprite.texture.resource_path != mage_skin_icon:
		_fail("Hero skin selection was not saved or applied by Player")
		return
	if not hero_stats.text.ends_with("DEF 20") or player.defense_bonus != 20:
		_fail("Equipping a new skin did not update Hero and Player defense")
		return
	player.take_damage(25)
	if player.current_hp != 80:
		_fail("Skin defense did not reduce incoming damage")
		return
	var inventory_ui := INVENTORY_UI_SCENE.instantiate()
	inventory_ui.player = player
	get_tree().root.add_child(inventory_ui)
	inventory_ui.get_node("OpenButton").pressed.emit()
	if not String(inventory_ui.stats_label.text).ends_with("DEF 20"):
		_fail("In-level Inventory did not show the active skin's defense")
		return
	inventory_ui.close_button.pressed.emit()
	inventory_ui.queue_free()
	apply_button.pressed.emit()
	player._apply_saved_shop_items(save_manager)
	if save_manager.equipped_shop_skin_id != "" or player.sprite.texture.resource_path != SHOP_ITEM_DATABASE.DEFAULT_SKIN_ICON or player.defense_bonus != 0 or not hero_stats.text.ends_with("DEF 0"):
		_fail("Removing the skin did not restore the default defense")
		return

	hero_menu.queue_free()
	await get_tree().process_frame
	var main_menu: Control = MAIN_MENU_SCENE.instantiate()
	get_tree().root.add_child(main_menu)
	await get_tree().process_frame
	if main_menu.get_node_or_null("BtnInventoryIcon") == null or main_menu.get_node_or_null("BtnHeroIcon") == null:
		_fail("Main menu is missing its Inventory or Hero icon")
		return
	var shop_hitbox := (main_menu.get_node("BtnShopIcon") as Button).get_global_rect()
	var inventory_hitbox := (main_menu.get_node("BtnInventoryIcon") as Button).get_global_rect()
	var hero_hitbox := (main_menu.get_node("BtnHeroIcon") as Button).get_global_rect()
	if shop_hitbox.intersects(inventory_hitbox) or inventory_hitbox.intersects(hero_hitbox):
		_fail("Main-menu icon hitboxes overlap")
		return
	if not _is_connected_to(main_menu.get_node("BtnInventoryIcon") as Button, "_on_inventory_pressed") or not _is_connected_to(main_menu.get_node("BtnHeroIcon") as Button, "_on_hero_pressed"):
		_fail("Main-menu Inventory or Hero icon is not wired to its handler")
		return
	main_menu.queue_free()
	player.queue_free()
	await get_tree().process_frame
	Player.reset_progress()
	print("Inventory/Hero persistence and UI smoke test passed")
	_finish(0)

func _is_connected_to(button: Button, method_name: String) -> bool:
	for connection in button.pressed.get_connections():
		if connection["callable"].get_method() == method_name:
			return true
	return false

func _fail(message: String) -> void:
	push_error(message)
	_finish(1)

func _finish(exit_code: int) -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	get_tree().quit(exit_code)
