extends Node

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const INVENTORY_MENU_SCENE: PackedScene = preload("res://scenes/inventory_menu.tscn")
const HERO_MENU_SCENE: PackedScene = preload("res://scenes/hero_menu.tscn")
const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/inventory_ui.tscn")
const MAIN_MENU_SCENE: PackedScene = preload("res://scenes/main_menu.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const TEST_SAVE_PATH := "user://inventory_hero_menu_smoke_save.json"

class TrainingDummy extends StaticBody2D:
	var damage_received: int = 0

	func take_damage(amount: int) -> void:
		damage_received += amount

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		"owned_shop_equipment_ids": ["iron_armor"],
		"owned_shop_skin_ids": ["skin_knight"],
		"equipped_shop_weapon_id": "",
		"equipped_shop_equipment_id": "iron_armor",
		"equipped_shop_skin_id": ""
	}))
	legacy_file.close()
	save_manager.load_progress()
	if not save_manager.loot_item_counts.is_empty() or save_manager.total_coins != 120:
		_fail("Legacy save without loot_item_counts did not load compatibly")
		return
	save_manager.complete_level_for_scene("res://scenes/level_boss_05.tscn")

	if not save_manager.buy_shop_potion("small", 30) or not save_manager.buy_shop_weapon("weapon_iron", 30):
		_fail("Could not buy test Shop items")
		return
	if not save_manager.buy_shop_skin("skin_dark_knight", 50):
		_fail("Could not buy test Skin")
		return
	if save_manager.equipped_shop_skin_id != "skin_paladin" or not save_manager.owned_shop_skin_ids.has("skin_paladin"):
		_fail("Legacy armor was not migrated into the matching defensive skin")
		return

	var player: Player = load("res://scenes/player.tscn").instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	player._apply_saved_shop_items(save_manager)
	if player.defense_bonus != 10 or player.active_skin_id != "skin_paladin":
		_fail("Legacy armor migration did not preserve the saved defense bonus")
		return
	save_manager.total_coins = 100
	if not save_manager.buy_shop_skin("skin_mage_knight", 50, true) or save_manager.equipped_shop_skin_id != "skin_mage_knight":
		_fail("A newly purchased skin was not equipped immediately")
		return
	save_manager.equip_shop_skin("")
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
	if not player.inventory.has("Pedang Algoritma") or player.inventory.has("Ramuan Kecil") or not player.inventory.has("Small Potion"):
		_fail("Persisted loot potion was not merged under the Shop name")
		return
	var combined_potion: Dictionary = player.inventory["Small Potion"]
	if int(combined_potion["quantity"]) != 3 or not combined_potion.has("shop_id") or not combined_potion.has("loot_id"):
		_fail("Matching Shop and loot potions were not combined with both sources tracked")
		return
	if player.equipped_weapon != "Pedang Algoritma":
		_fail("Saved loot weapon selection was not read by Player")
		return
	save_manager.loot_item_counts["loot_xor_staff"] = 1
	save_manager.loot_item_counts["loot_and_spear"] = 1
	save_manager.loot_item_counts["loot_healing_potion"] = 1

	var inventory_menu: Control = INVENTORY_MENU_SCENE.instantiate()
	get_tree().root.add_child(inventory_menu)
	await get_tree().process_frame
	var inventory_artwork := inventory_menu.get_node("Background") as TextureRect
	if String(inventory_artwork.texture.resource_path) != "res://assets/shop_inventory_hero_pack/Inventory.png" or inventory_artwork.material == null:
		_fail("Inventory screen is not using the supplied artwork and shader")
		return
	var inventory_items: GridContainer = inventory_menu.get_node("Content/ItemPanel/Scroll/ItemList")
	if inventory_items.get_child_count() != 2:
		_fail("Inventory screen did not combine matching potions and retain distinct potions")
		return
	if String((inventory_items.get_child(0) as Button).get_meta("item_id", "")) != "small":
		_fail("Combined potion card did not use the Shop potion identity")
		return
	for card in inventory_items.get_children():
		var card_button := card as Button
		var count_label: Label
		var card_content: VBoxContainer
		for child in card_button.get_children():
			card_content = child as VBoxContainer
			if card_content:
				break
		if card_content:
			for child in card_content.get_children():
				var label := child as Label
				if label and label.text.begins_with("Jumlah:"):
					count_label = label
					break
		if count_label == null:
			_fail("Potion item card is missing its quantity label")
			return
		var card_rect := card_button.get_global_rect()
		var count_rect := count_label.get_global_rect()
		if count_rect.position.y < card_rect.position.y or count_rect.end.y > card_rect.end.y:
			_fail("Potion quantity label must remain inside its item card frame")
			return
		if String(card_button.get_meta("item_id", "")) == "small" and count_label.text != "Jumlah: 3":
			_fail("Combined Small Potion card did not show the total Shop and loot quantity")
			return
	var inventory_scroll: ScrollContainer = inventory_menu.get_node("Content/ItemPanel/Scroll")
	if inventory_scroll.size.x < 76.0 * 3.0 + 5.0 * 2.0:
		_fail("All three Inventory columns must fit inside the scroll viewport")
		return
	await _click_control(inventory_items.get_child(0) as Button)
	if not inventory_menu.get_node("Content/Details/ItemName").visible:
		_fail("Selecting an Inventory item did not show its details")
		return
	if not (inventory_items.get_child(0) as Button).button_pressed:
		_fail("Selected Inventory item does not have a visible selected state")
		return
	await _click_control(inventory_items.get_child(1) as Button)
	if (inventory_items.get_child(0) as Button).button_pressed or not (inventory_items.get_child(1) as Button).button_pressed:
		_fail("Inventory selection highlight did not move to the clicked item")
		return
	await _click_control(inventory_menu.get_node("Content/Categories/Skin") as Button)
	if inventory_menu.get("selected_category") != "Skin":
		_fail("Skin category did not receive a real click")
		return
	if inventory_menu.has_node("Content/Details/UseButton"):
		_fail("Main-menu Inventory must not expose an in-level potion-use action")
		return
	if inventory_menu.has_node("Content/Categories/Armor") or inventory_menu.get_node("Content/Categories").get_child_count() != 3:
		_fail("Inventory must use the supplied three-category artwork without an Armor tab")
		return
	if not inventory_menu.has_node("Footer/BackButton"):
		_fail("Inventory screen is missing its return button hit target")
		return
	var inventory_back_button := inventory_menu.get_node("Footer/BackButton") as Button
	if not _is_connected_to(inventory_back_button, "_return_to_menu"):
		_fail("Inventory return button is not connected")
		return
	if inventory_back_button.get_global_rect().position.distance_to(Vector2(485.0, 302.0)) > 1.0:
		_fail("Inventory return hit target is not aligned with the supplied artwork")
		return
	if inventory_back_button.get_theme_stylebox("hover").get_class() != "StyleBoxEmpty":
		_fail("Inventory hover state should not draw a blank box over the artwork back button")
		return
	var inventory_status := inventory_menu.get_node("Content/Details/ItemStatus") as Label
	var inventory_detail_panel := inventory_menu.get_node("Content/Details") as Control
	if inventory_status.get_global_rect().end.y > inventory_detail_panel.get_global_rect().end.y - 12.0:
		_fail("Inventory item quantity/status must sit higher inside the detail frame")
		return
	inventory_back_button.pressed.disconnect(Callable(inventory_menu, "_return_to_menu"))
	var back_clicked := [false]
	inventory_back_button.pressed.connect(func(): back_clicked[0] = true)
	await _click_control(inventory_back_button)
	if not back_clicked[0]:
		_fail("Inventory back button did not receive a real click on its artwork")
		return
	inventory_menu.queue_free()
	player.current_hp = player.max_hp - 50
	if player.use_consumable("Small Potion") != 20:
		_fail("Combined potion did not retain the Shop potion's healing effect")
		return
	if save_manager.get_shop_potion_count("small") != 0 or save_manager.get_loot_item_count("loot_small_potion") != 2:
		_fail("Using the combined potion did not consume the Shop source first")
		return
	if player.use_consumable("Small Potion") != 20 or save_manager.get_loot_item_count("loot_small_potion") != 1:
		_fail("Using the combined potion did not consume the remaining loot source")
		return

	var inventory_ui: CanvasLayer = INVENTORY_UI_SCENE.instantiate()
	get_tree().root.add_child(inventory_ui)
	await get_tree().process_frame
	var modal_artwork := inventory_ui.get_node("Modal/Overlay/Panel/Artwork") as TextureRect
	if String(modal_artwork.texture.resource_path) != "res://assets/shop_inventory_hero_pack/inventory_modal.png" or modal_artwork.material == null:
		_fail("In-game Inventory modal is not using the supplied artwork and shader")
		return
	var inventory_open_button := inventory_ui.get_node("OpenButton") as Button
	if not inventory_open_button.text.is_empty() or String(inventory_open_button.icon.resource_path) != "res://assets/shop_inventory_hero_pack/inventory_badge.tres":
		_fail("In-level Inventory should be opened using only the backpack icon")
		return
	if inventory_open_button.offset_left != -40.0 or inventory_open_button.offset_right != -6.0 or inventory_open_button.offset_top != 43.0:
		_fail("In-level Inventory backpack icon should sit directly below the pause button")
		return
	inventory_ui.queue_free()
	await get_tree().process_frame

	var pause_menu: CanvasLayer = PAUSE_MENU_SCENE.instantiate()
	get_tree().root.add_child(pause_menu)
	await get_tree().process_frame
	var pause_button := pause_menu.get_node("PauseButton") as TextureButton
	var pause_artwork := pause_button.texture_normal as AtlasTexture
	if pause_artwork == null or pause_artwork.atlas.resource_path != "res://assets/timer_hud_strip.png" or pause_artwork.region != Rect2(650.0, 0.0, 185.0, 195.0):
		_fail("In-level Pause button should display the pause icon from the timer strip")
		return
	await _click_control(pause_button)
	if not bool(pause_menu.get("is_open")):
		_fail("In-level Pause button did not open the pause menu on a real click")
		return
	pause_menu.call("_close_pause_menu")
	pause_menu.queue_free()
	await get_tree().process_frame

	var hero_menu: Control = HERO_MENU_SCENE.instantiate()
	get_tree().root.add_child(hero_menu)
	await get_tree().process_frame
	var hero_artwork := hero_menu.get_node("Background") as TextureRect
	if String(hero_artwork.texture.resource_path) != "res://assets/shop_inventory_hero_pack/Hero.png" or hero_artwork.material == null:
		_fail("Hero screen is not using the supplied artwork and shader")
		return
	if not _is_connected_to(hero_menu.get_node("Footer/BackButton") as Button, "_return_to_menu"):
		_fail("Hero return button is not connected")
		return
	if hero_menu.has_node("ChoiceDetails/ArmorSlot"):
		_fail("Hero screen must not display an Armor control")
		return
	if (hero_menu.get_node("HeroPanel/HeroPreview") as TextureRect).texture.resource_path != "res://assets/Player/knight_shop_front.tres":
		_fail("Default Hero preview must use the supplied detailed Knight artwork")
		return
	if hero_menu.get_node("Slots/SkinSlot").size.x < 190.0 or hero_menu.get_node("Slots/WeaponSlot").size.x < 190.0:
		_fail("Hero slot hit areas do not line up with the artwork tabs")
		return
	var candidate_list: VBoxContainer = hero_menu.get_node("Choices/Scroll/CandidateList")
	var apply_button := hero_menu.get_node("ChoiceDetails/ApplyButton") as Button
	if apply_button.text != "Pasang" or apply_button.alignment != HORIZONTAL_ALIGNMENT_CENTER or apply_button.get_theme_font_size("font_size") != 11:
		_fail("Hero action text should be centered and fit inside its artwork frame")
		return
	await _click_control(hero_menu.get_node("Slots/WeaponSlot") as Button)
	await get_tree().process_frame
	if candidate_list.get_child_count() != 4:
		_fail("Hero screen did not offer all owned Shop and loot weapons")
		return
	var candidate_scroll := hero_menu.get_node("Choices/Scroll") as ScrollContainer
	if candidate_list.size.y > candidate_scroll.size.y:
		_fail("Hero candidate list is clipped before its last row can be viewed")
		return
	var first_candidate := candidate_list.get_child(0) as Button
	if first_candidate.get_theme_stylebox("normal").get_class() != "StyleBoxFlat" or first_candidate.get_theme_stylebox("pressed").get_class() != "StyleBoxFlat":
		_fail("Hero candidates must have visible frames and a distinct selected frame")
		return
	var details := hero_menu.get_node("ChoiceDetails")
	var detail_name := details.get_node("ItemName") as Label
	var detail_description := details.get_node("ItemDescription") as Label
	var detail_stats := details.get_node("ItemStats") as Label
	var detail_apply := details.get_node("ApplyButton") as Button
	if detail_name.get_global_rect().intersects(detail_description.get_global_rect()) or detail_description.get_global_rect().intersects(detail_stats.get_global_rect()) or detail_stats.get_global_rect().intersects(detail_apply.get_global_rect()):
		_fail("Hero detail text and action button must have separate, readable rows")
		return
	await _click_control(candidate_list.get_child(0) as Button)
	await _click_control(apply_button)
	await get_tree().process_frame
	if apply_button.text != "Lepas":
		_fail("Hero equipped-state caption did not update inside the artwork button")
		return
	if save_manager.equipped_shop_weapon_id != "weapon_iron":
		_fail("Hero screen could not equip the owned Shop weapon")
		return
	if player.equipped_weapon != "Iron Sword":
		_fail("Player did not immediately use the weapon selected in Hero")
		return

	await _click_control(hero_menu.get_node("Slots/SkinSlot") as Button)
	await get_tree().process_frame
	var skin_candidate_button: Button
	for candidate_button in candidate_list.get_children():
		if candidate_button.text == String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_paladin"]["name"]):
			skin_candidate_button = candidate_button
			break
	if skin_candidate_button == null:
		_fail("Hero skin candidate is missing")
		return
	await _click_control(skin_candidate_button)
	var preview_views := load(String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_paladin"]["views"])) as SpriteFrames
	if (hero_menu.get_node("HeroPanel/HeroPreview") as TextureRect).texture != preview_views.get_frame_texture(&"down", 0):
		_fail("Selecting a skin did not update the Hero preview to its character art")
		return
	await _click_control(hero_menu.get_node("ChoiceDetails/ApplyButton") as Button)
	await get_tree().process_frame
	if save_manager.equipped_shop_skin_id != "skin_paladin" or player.active_skin_texture.resource_path != String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_paladin"]["icon"]):
		_fail("Hero skin selection was not saved or immediately used by Player")
		return
	if player.active_skin_views.resource_path != String(SHOP_ITEM_DATABASE.CHARACTER_ITEMS["skin_paladin"]["views"]):
		_fail("Player did not use the directional frames for the selected skin")
		return
	player.facing_direction = Vector2.UP
	player._set_sprite_frame(0)
	if player.sprite.texture != player.active_skin_views.get_frame_texture(&"up", 0):
		_fail("Player did not show the selected skin's upward-facing character art")
		return

	var synced_inventory: Control = INVENTORY_MENU_SCENE.instantiate()
	get_tree().root.add_child(synced_inventory)
	await get_tree().process_frame
	var synced_items := synced_inventory.get_node("Content/ItemPanel/Scroll/ItemList")
	var synced_stats := synced_inventory.get_node("Content/Details/ItemStats") as Label
	var synced_status := synced_inventory.get_node("Content/Details/ItemStatus") as Label
	for category in ["Skin", "Weapon"]:
		synced_inventory._select_category(category)
		hero_menu._select_slot(category.to_lower())
		var inventory_ids: Array[String] = []
		var hero_ids: Array[String] = []
		for card in synced_items.get_children():
			inventory_ids.append(String(card.get_meta("item_id")))
		for candidate in candidate_list.get_children():
			hero_ids.append(String(candidate.get_meta("candidate_id")))
		if inventory_ids != hero_ids or (category == "Skin" and not hero_ids.has("angel_of_hanhan")):
			_fail("Hero and Inventory must display the same owned %s entries" % category)
			return
		if synced_stats.text != detail_stats.text or synced_status.text != "Terpasang" or apply_button.text != "Lepas":
			_fail("Hero and Inventory must agree on the equipped %s and its stats" % category)
			return
	synced_inventory.queue_free()

	save_manager.equipped_shop_skin_id = ""
	player._apply_saved_shop_items(save_manager)
	if player.active_skin_views.resource_path != "res://assets/Player/knight_directions.tres":
		_fail("Player did not use the new default directional character art")
		return
	if player.sprite.texture != player.active_skin_views.get_frame_texture(&"up", 0):
		_fail("Default character did not render from its directional sprite frames")
		return

	hero_menu.queue_free()
	await get_tree().process_frame
	var main_menu: Control = MAIN_MENU_SCENE.instantiate()
	get_tree().root.add_child(main_menu)
	await get_tree().process_frame
	if main_menu.get_node_or_null("BtnInventoryIcon") == null or main_menu.get_node_or_null("BtnHeroIcon") == null:
		_fail("Main menu is missing its Inventory or Hero icon")
		return
	var hero_icon := (main_menu.get_node("HeroIconSource") as Sprite2D).texture
	var inventory_icon := (main_menu.get_node("InventoryIconSource") as Sprite2D).texture
	if not hero_icon is AtlasTexture or String((hero_icon as AtlasTexture).atlas.resource_path) != "res://assets/shop_inventory_hero_pack/Pixel Knight Helmet Badge.png":
		_fail("Main-menu Hero icon is not using the supplied knight badge artwork")
		return
	if (hero_icon as AtlasTexture).region != Rect2(82, 18, 1090, 1167) or (main_menu.get_node("HeroIconSource") as Sprite2D).scale != Vector2(0.04, 0.04):
		_fail("Main-menu Hero icon crop or scale does not fit the supplied artwork")
		return
	if not inventory_icon is AtlasTexture or String((inventory_icon as AtlasTexture).atlas.resource_path) != "res://assets/shop_inventory_hero_pack/Blue pixel backpack sprite.png":
		_fail("Main-menu Inventory icon is not using the supplied backpack artwork")
		return
	if (inventory_icon as AtlasTexture).region != Rect2(300, 309, 654, 674) or (main_menu.get_node("InventoryIconSource") as Sprite2D).scale != Vector2(0.062, 0.062):
		_fail("Main-menu Inventory icon crop or scale does not fit the supplied artwork")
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
	if not await _verify_live_loadout(save_manager):
		return
	print("Inventory/Hero persistence and UI smoke test passed")
	_finish(0)

func _verify_live_loadout(save_manager: Node) -> bool:
	if not save_manager.buy_shop_weapon("weapon_flame", 0):
		_fail("Could not set up the Flame Sword for the loadout test")
		return false
	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(level)
	var player := level.get_node("Player") as Player
	player.attack_sfx.stream = null
	var hud := level.get_node("HUD") as GameHUD
	var inventory_ui := hud.inventory_ui
	var shop := (load("res://scenes/shop_ui.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(shop)
	shop._select_category("Skin / Karakter")
	shop._select_item("skin_paladin")

	var target := TrainingDummy.new()
	target.collision_layer = player.attack_zone.collision_mask
	target.collision_mask = 0
	target.position = player.position + player.attack_zone.position
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	collision.shape = shape
	target.add_child(collision)
	level.add_child(target)
	await get_tree().physics_frame
	await get_tree().physics_frame

	inventory_ui._open_inventory()
	if not player.toggle_weapon("Flame Sword") or hud.attack_label.text != "ATK: 45" or not String(inventory_ui.stats_label.text).contains("ATK 45"):
		_fail("Equipping Flame Sword did not update both the HUD and the open inventory")
		return false
	if not player.toggle_weapon("Flame Sword") or hud.attack_label.text != "ATK: 25" or not player.toggle_weapon("Flame Sword"):
		_fail("Unequipping Flame Sword did not restore base ATK")
		return false
	inventory_ui._close_inventory()
	player.perform_attack()
	if target.damage_received != 45:
		_fail("The first hit after equipping Flame Sword did not deal the displayed 45 damage")
		return false

	save_manager.select_playable_hero("angel_of_hanhan")
	save_manager.equip_shop_weapon("loot_algorithm_sword")
	var shop_status := shop.get_node("ItemDetails/DetailStatus") as Label
	if player.is_attacking or hud.attack_label.text != "ATK: 85" or not shop_status.text.begins_with("DIMILIKI"):
		_fail("Angel should end the old attack and combine base ATK with the equipped loot weapon")
		return false
	player.perform_attack()
	if target.damage_received != 130:
		_fail("Angel's first hit did not deal the displayed 85 damage")
		return false

	shop._perform_item_action("skin_paladin")
	if hud.attack_label.text != "ATK: 50" or hud.defense_label.text != "DEF: 10" or player.active_skin_id != "skin_paladin":
		_fail("Equipping an owned skin in Shop did not activate the knight and restore its loot weapon")
		return false
	player.perform_attack()
	if target.damage_received != 180:
		_fail("The knight's first hit after returning from Angel did not deal the displayed 50 damage")
		return false

	save_manager.select_playable_hero("angel_of_hanhan")
	if not save_manager.buy_shop_skin("skin_angel_knight", 0, true) or hud.defense_label.text != "DEF: 25" or hud.attack_label.text != "ATK: 50":
		_fail("Buying a skin while Angel is active did not equip it immediately")
		return false
	var previous_hp := player.current_hp
	player.take_damage(20)
	if previous_hp - player.current_hp != 15:
		_fail("Incoming damage did not use the newly equipped skin's 25 percent defense")
		return false
	await get_tree().create_timer(0.2).timeout
	shop.queue_free()
	level.queue_free()
	await get_tree().process_frame
	save_manager.load_progress()
	if save_manager.get_active_skin_id() != "skin_angel_knight" or save_manager.get_active_weapon_id() != "loot_algorithm_sword":
		_fail("The active skin and loot weapon did not survive reloading the save")
		return false
	return true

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

func _click_control(control: Control) -> void:
	await get_tree().process_frame
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	get_tree().root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	get_tree().root.push_input(event, true)
	await get_tree().process_frame
	event.pressed = false
	get_tree().root.push_input(event, true)
	await get_tree().process_frame
