extends Node

const INVENTORY_MENU_SCENE: PackedScene = preload("res://scenes/inventory_menu.tscn")
const TEST_SAVE_PATH := "user://potion_merge_smoke_save.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_tree().root.get_node("SaveManager")
	save_manager.save_path_override = TEST_SAVE_PATH
	save_manager.shop_potion_counts.clear()
	save_manager.loot_item_counts.clear()
	save_manager.shop_potion_counts["small"] = 1
	save_manager.loot_item_counts["loot_small_potion"] = 2
	save_manager.loot_item_counts["loot_healing_potion"] = 1

	Player.reset_progress()
	var player: Player = load("res://scenes/player.tscn").instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	var potion: Dictionary = player.inventory.get("Small Potion", {})
	if int(potion.get("quantity", 0)) != 3 or player.inventory.has("Ramuan Kecil"):
		_fail("Player inventory did not merge matching potions under the Shop name")
		return

	var inventory_menu: Control = INVENTORY_MENU_SCENE.instantiate()
	get_tree().root.add_child(inventory_menu)
	await get_tree().process_frame
	var item_list: GridContainer = inventory_menu.get_node("Content/ItemPanel/Scroll/ItemList")
	if item_list.get_child_count() != 2:
		_fail("Inventory menu did not merge duplicate-effect potions or retain the distinct potion")
		return
	var small_card := item_list.get_child(0) as Button
	if String(small_card.get_meta("item_id", "")) != "small":
		_fail("Merged potion card did not use the Shop item identity")
		return
	var small_card_labels: Array[String] = []
	for child in small_card.get_child(0).get_children():
		if child is Label:
			small_card_labels.append((child as Label).text)
	if not small_card_labels.has("Small Potion") or not small_card_labels.has("Jumlah: 3"):
		_fail("Merged potion card did not show the Shop name and combined quantity")
		return

	player.current_hp = player.max_hp - 50
	if player.use_consumable("Small Potion") != 20:
		_fail("Merged potion did not retain the Shop potion healing effect")
		return
	if save_manager.get_shop_potion_count("small") != 0 or save_manager.get_loot_item_count("loot_small_potion") != 2:
		_fail("First use did not decrement the Shop source")
		return
	if player.use_consumable("Small Potion") != 20 or save_manager.get_loot_item_count("loot_small_potion") != 1:
		_fail("Next use did not decrement the loot source")
		return

	print("POTION_MERGE_SMOKE_OK")
	_remove_test_save()
	get_tree().quit()

func _fail(message: String) -> void:
	push_error(message)
	_remove_test_save()
	get_tree().quit(1)

func _remove_test_save() -> void:
	var save_path := ProjectSettings.globalize_path(TEST_SAVE_PATH)
	if FileAccess.file_exists(save_path):
		var error := DirAccess.remove_absolute(save_path)
		if error != OK:
			push_warning("Could not remove temporary potion test save: %s" % error_string(error))
