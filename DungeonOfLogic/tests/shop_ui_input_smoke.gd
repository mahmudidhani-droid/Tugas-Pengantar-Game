extends SceneTree

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := root.get_node_or_null("SaveManager")
	if save_manager == null:
		push_error("SaveManager autoload is unavailable")
		quit(1)
		return
	save_manager.set("total_coins", 0)
	save_manager.shop_potion_counts.clear()
	save_manager.owned_shop_weapon_ids.clear()
	save_manager.owned_shop_skin_ids.clear()
	save_manager.owned_shop_skin_ids.append("skin_knight")
	save_manager.equipped_shop_weapon_id = ""
	save_manager.equipped_shop_skin_id = "skin_knight"
	var shop: Control = load("res://scenes/shop_ui.tscn").instantiate()
	root.add_child(shop)
	await process_frame
	for node_path in [
		"ShopArtwork",
		"ItemGrid/CategoryButtons/CategoryPotion",
		"ItemGrid/ItemCards/PotionCards/PotionSmall",
		"ItemGrid/ItemCards/WeaponCards/WeaponHoly",
		"ItemGrid/ItemCards/CharacterCards/SkinAngelKnight",
		"CoinValueMask/CoinBalance",
		"ItemDetails/DetailAction",
		"BtnBack"
	]:
		if not shop.has_node(node_path):
			push_error("Shop control is missing from the editable scene: " + node_path)
			quit(1)
			return
	var coin_mask: Panel = shop.get_node("CoinValueMask")
	if coin_mask.get_theme_stylebox("panel").get_class() != "StyleBoxEmpty":
		push_error("The coin balance should not have a solid background mask")
		quit(1)
		return
	var shop_artwork: TextureRect = shop.get_node("ShopArtwork")
	if shop_artwork.stretch_mode != TextureRect.STRETCH_SCALE or shop_artwork.size != Vector2(640.0, 360.0):
		push_error("Shop artwork must scale to the full design viewport")
		quit(1)
		return
	var item_icon: TextureRect = shop.get_node("ItemDetails/SelectedItemIcon")
	if item_icon.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		push_error("Item detail icons must fit without cropping")
		quit(1)
		return
	for weapon_id in SHOP_ITEM_DATABASE.WEAPON_ITEMS:
		var definition: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id]
		var weapon_texture := load(String(definition["icon"])) as Texture2D
		if weapon_texture == null:
			push_error("Missing weapon art for " + String(weapon_id))
			quit(1)
			return
		var weapon_image: Image = weapon_texture.get_image()
		if weapon_image.get_pixel(0, 0).a > 0.05:
			push_error("Weapon art background is not transparent for " + String(weapon_id))
			quit(1)
			return
	for potion_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
		var definition: Dictionary = SHOP_ITEM_DATABASE.POTION_ITEMS[potion_id]
		var potion_texture := load(String(definition["icon"])) as Texture2D
		if potion_texture == null:
			push_error("Missing potion art for " + String(potion_id))
			quit(1)
			return
		var potion_image := potion_texture.get_image()
		for corner in [Vector2i.ZERO, Vector2i(potion_image.get_width() - 1, 0), Vector2i(0, potion_image.get_height() - 1), Vector2i(potion_image.get_width() - 1, potion_image.get_height() - 1)]:
			if potion_image.get_pixelv(corner).a > 0.05:
				push_error("Potion art background is not transparent for " + String(potion_id))
				quit(1)
				return
	await _click(Vector2(50.0, 145.0))
	if shop.get("selected_category") != "Weapon":
		push_error("Weapon tab did not receive click")
		quit(1)
		return
	await _click(Vector2(250.0, 130.0))
	if shop.get("selected_item_id") != "weapon_flame":
		push_error("Weapon card did not receive click")
		quit(1)
		return
	var detail_action: Button = shop.get_node("ItemDetails/DetailAction")
	var action_artwork: TextureRect = shop.get_node("ShopArtwork/ActionArtwork")
	var action_caption: Label = shop.get_node("ItemDetails/DetailAction/ActionCaption")
	var purchase_color_material := action_artwork.material as ShaderMaterial
	if detail_action.text != "":
		push_error("Detail hit target should not obscure the artwork button")
		quit(1)
		return
	if action_artwork.texture != shop_artwork.texture or purchase_color_material.get_shader_parameter("action_mode") != 1 or action_caption.visible:
		push_error("The purchase artwork should show a dimmed baked caption when coins are insufficient")
		quit(1)
		return
	save_manager.set("total_coins", int(SHOP_ITEM_DATABASE.WEAPON_ITEMS["weapon_flame"]["price"]))
	await process_frame
	if purchase_color_material.get_shader_parameter("action_mode") != 2:
		push_error("The purchase artwork should brighten when the player can afford the item")
		quit(1)
		return
	detail_action.pressed.disconnect(Callable(shop, "_perform_selected_item_action"))
	var detail_clicked := [false]
	detail_action.pressed.connect(func(): detail_clicked[0] = true)
	await _click(Vector2(550.0, 281.0))
	if not detail_clicked[0]:
		push_error("Detail action button did not receive click")
		quit(1)
		return
	await _click(Vector2(50.0, 215.0))
	if shop.get("selected_category") != "Skin / Karakter":
		push_error("Skin tab did not receive click")
		quit(1)
		return
	if not action_caption.visible or purchase_color_material.get_shader_parameter("action_mode") != 3:
		push_error("Owned skins should show the action caption over a clean button background")
		quit(1)
		return
	var categories: Dictionary = shop.get("category_buttons")
	if categories.size() != 3 or categories.has("Equipment"):
		push_error("Equipment should not be listed in the Shop")
		quit(1)
		return
	if shop.get("background").texture.resource_path != "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/shop_display_item/ahop_display_character.png":
		push_error("New character artwork did not load when selecting its category")
		quit(1)
		return
	await _click(Vector2(50.0, 145.0))
	if shop.get("background").texture.resource_path != "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/shop_display_item/shop_display_weapon.png":
		push_error("New weapon artwork did not load when selecting its category")
		quit(1)
		return
	await _click(Vector2(50.0, 80.0))
	if shop.get("background").texture.resource_path != "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/shop_display_item/shop_display_potion.png":
		push_error("New potion artwork did not load when selecting its category")
		quit(1)
		return
	await _click(Vector2(292.0, 130.0))
	if shop.get("selected_item_id") != "medium":
		push_error("The second potion card did not receive the click")
		quit(1)
		return
	var detail_icon: TextureRect = shop.get_node("ItemDetails/SelectedItemIcon")
	if detail_icon.texture.resource_path != String(SHOP_ITEM_DATABASE.POTION_ITEMS["medium"]["icon"]):
		push_error("Selecting a potion did not update the Shop detail panel")
		quit(1)
		return
	await _click(Vector2(190.0, 130.0))
	if shop.get("selected_item_id") != "small":
		push_error("The first potion card did not receive the click")
		quit(1)
		return

	var main_menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(main_menu)
	current_scene = main_menu
	await process_frame
	if main_menu.get_node_or_null("BtnShop") != null or main_menu.get_node_or_null("BtnShopIcon") == null:
		push_error("The separate small Shop button should be replaced by the placed Shop icon hit target")
		quit(1)
		return
	await _click(Vector2(600.0, 25.0))
	if current_scene == null or current_scene.scene_file_path != "res://scenes/shop_ui.tscn":
		push_error("The placed Shop icon did not open the full Shop screen")
		quit(1)
		return
	print("Shop input smoke test passed")
	quit(0)

func _click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await process_frame
