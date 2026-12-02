extends Node

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const INVENTORY_MENU_SCENE: PackedScene = preload("res://scenes/inventory_menu.tscn")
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
		"owned_shop_equipment_ids": [],
		"owned_shop_skin_ids": ["skin_knight"],
		"equipped_shop_weapon_id": "",
		"equipped_shop_equipment_id": "",
		"equipped_shop_skin_id": ""
	}))
	legacy_file.close()
	save_manager.load_progress()
	if not save_manager.loot_item_counts.is_empty() or save_manager.total_coins != 120:
		_fail("Legacy save without loot_item_counts did not load compatibly")
		return

	if not save_manager.buy_shop_potion("small", 30) or not save_manager.buy_shop_weapon("weapon_iron", 30):
		_fail("Could not buy test Shop items")
		return
	if not save_manager.buy_shop_skin("skin_paladin", 50):
		_fail("Could not buy test Skin")
		return

	var player: Player = load("res://scenes/player.tscn").instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	player._apply_saved_shop_items(save_manager)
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
	if not inventory_menu.has_node("Content/Categories/Armor") or not inventory_menu.has_node("Footer/BackButton"):
		_fail("Inventory screen is missing an editable category or return button")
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
	if not String(hero_menu.get_node("Slots/CurrentArmor").text).begins_with("Kosong"):
		_fail("Hero screen should show a clean empty state when no armor is owned")
		return
	save_manager.owned_shop_equipment_ids.append("iron_armor")
	hero_menu.get_node("Slots/ArmorSlot").pressed.emit()
	await get_tree().process_frame
	var candidate_list: VBoxContainer = hero_menu.get_node("Choices/Scroll/CandidateList")
	if candidate_list.get_child_count() != 1:
		_fail("Hero screen did not show owned armor")
		return
	var armor_candidate: Dictionary = SHOP_ITEM_DATABASE.EQUIPMENT_ITEMS["iron_armor"].duplicate(true)
	armor_candidate["id"] = "iron_armor"
	hero_menu._select_candidate(armor_candidate)
	hero_menu.get_node("ChoiceDetails/ApplyButton").pressed.emit()
	await get_tree().process_frame
	if save_manager.equipped_shop_equipment_id != "iron_armor":
		_fail("Hero screen could not equip owned armor")
		return
	player._apply_saved_shop_items(save_manager)
	if player.equipped_armor != "Iron Armor" or player.defense_bonus != 10:
		_fail("Player did not read the armor selected in Hero")
		return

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
	var paladin_candidate: Dictionary = {}
	for item_id in save_manager.owned_shop_skin_ids:
		if String(item_id) == "skin_paladin":
			paladin_candidate = SHOP_ITEM_DATABASE.CHARACTER_ITEMS[String(item_id)].duplicate(true)
			paladin_candidate["id"] = String(item_id)
	hero_menu._select_candidate(paladin_candidate)
	hero_menu.get_node("ChoiceDetails/ApplyButton").pressed.emit()
	await get_tree().process_frame
	player._apply_saved_shop_items(save_manager)
	if save_manager.equipped_shop_skin_id != "skin_paladin" or player.active_skin_texture.resource_path != String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_paladin"]["icon"]):
		_fail("Hero skin selection was not saved or read by Player")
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
