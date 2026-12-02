extends Node

const SAVE_PATH := "user://dungeon_of_logic_save.json"
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const SHOP_WEAPON_ID_MIGRATIONS := {
	"iron": "weapon_iron",
	"flame": "weapon_flame",
	"frost": "weapon_frost",
	"thunder": "weapon_thunder",
	"holy": "weapon_holy"
}
const SHOP_SKIN_ID_MIGRATIONS := {
	"knight": "skin_knight",
	"paladin": "skin_paladin",
	"dark_knight": "skin_dark_knight",
	"mage_knight": "skin_mage_knight",
	"angel_knight": "skin_angel_knight"
}
const LEVELS: Array[Dictionary] = [
	{
		"id": "level_1",
		"name": "LEVEL 1",
		"scene": "res://scenes/level_01.tscn",
		"completion_scene": "res://scenes/level_boss.tscn"
	},
	{
		"id": "level_2",
		"name": "LEVEL 2",
		"scene": "res://scenes/level_02.tscn",
		"completion_scene": "res://scenes/level_boss_02.tscn"
	},
	{
		"id": "level_3",
		"name": "LEVEL 3",
		"scene": "res://scenes/level_03.tscn",
		"completion_scene": "res://scenes/level_boss_03.tscn"
	},
	{
		"id": "level_4",
		"name": "LEVEL 4",
		"scene": "res://scenes/level_04.tscn",
		"completion_scene": "res://scenes/level_boss_04.tscn"
	},
	{
		"id": "level_5",
		"name": "LEVEL 5",
		"scene": "res://scenes/level_05.tscn",
		"completion_scene": "res://scenes/level_boss_05.tscn"
	}
]

var highest_unlocked_index: int = 0
var completed_level_ids: Array[String] = []
var total_coins: int = 0
var claimed_level_reward_ids: Array[String] = []
var claimed_crystal_reward_ids: Array[String] = []
var crystal_reward_this_run: int = 0
var shop_potion_counts: Dictionary = {}
var loot_item_counts: Dictionary = {}
var owned_shop_weapon_ids: Array[String] = []
var owned_shop_equipment_ids: Array[String] = []
var owned_shop_skin_ids: Array[String] = []
var equipped_shop_weapon_id: String = ""
var equipped_shop_equipment_id: String = ""
var equipped_shop_skin_id: String = ""
var save_path_override: String = ""

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	highest_unlocked_index = 0
	completed_level_ids.clear()
	total_coins = 0
	claimed_level_reward_ids.clear()
	claimed_crystal_reward_ids.clear()
	crystal_reward_this_run = 0
	shop_potion_counts.clear()
	loot_item_counts.clear()
	owned_shop_weapon_ids.clear()
	owned_shop_equipment_ids.clear()
	owned_shop_skin_ids.clear()
	equipped_shop_weapon_id = ""
	equipped_shop_equipment_id = ""
	equipped_shop_skin_id = ""
	for skin_id in SHOP_ITEM_DATABASE.CHARACTER_ITEMS:
		var definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS[skin_id]
		if bool(definition.get("default_owned", false)):
			owned_shop_skin_ids.append(String(skin_id))
	var save_path := SAVE_PATH if save_path_override.is_empty() else save_path_override
	if not FileAccess.file_exists(save_path):
		return

	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_warning("Tidak dapat membuka file progres: %s" % FileAccess.get_open_error())
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		push_warning("File progres Dungeon of Logic tidak valid; menggunakan progres awal.")
		return

	var data: Dictionary = parsed
	highest_unlocked_index = clampi(int(data.get("highest_unlocked_index", 0)), 0, LEVELS.size() - 1)
	total_coins = maxi(0, int(data.get("total_coins", 0)))
	var claimed_levels: Variant = data.get("claimed_level_reward_ids", [])
	if claimed_levels is Array:
		for reward_id in claimed_levels:
			if reward_id is String and not claimed_level_reward_ids.has(reward_id):
				claimed_level_reward_ids.append(reward_id)
	var claimed_crystals: Variant = data.get("claimed_crystal_reward_ids", [])
	if claimed_crystals is Array:
		for reward_id in claimed_crystals:
			if reward_id is String and not claimed_crystal_reward_ids.has(reward_id):
				claimed_crystal_reward_ids.append(reward_id)
	var saved_potions: Variant = data.get("shop_potion_counts", {})
	if saved_potions is Dictionary:
		for potion_id in saved_potions:
			if potion_id is String and int(saved_potions[potion_id]) > 0:
				shop_potion_counts[potion_id] = int(saved_potions[potion_id])
	var saved_weapons: Variant = data.get("owned_shop_weapon_ids", [])
	if saved_weapons is Array:
		for item_id in saved_weapons:
			if item_id is String:
				var canonical_id := _migrate_shop_id(item_id, SHOP_WEAPON_ID_MIGRATIONS)
				if not owned_shop_weapon_ids.has(canonical_id):
					owned_shop_weapon_ids.append(canonical_id)
	var saved_loot_items: Variant = data.get("loot_item_counts", {})
	if saved_loot_items is Dictionary:
		for item_id in saved_loot_items:
			if not item_id is String or not SHOP_ITEM_DATABASE.LOOT_ITEMS.has(item_id):
				continue
			var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
			var quantity := int(saved_loot_items[item_id])
			if quantity <= 0:
				continue
			loot_item_counts[item_id] = 1 if String(definition["type"]) == "weapon" else quantity
	var saved_equipment: Variant = data.get("owned_shop_equipment_ids", [])
	if saved_equipment is Array:
		for item_id in saved_equipment:
			if item_id is String and not owned_shop_equipment_ids.has(item_id):
				owned_shop_equipment_ids.append(item_id)
	var saved_skins: Variant = data.get("owned_shop_skin_ids", [])
	if saved_skins is Array:
		for item_id in saved_skins:
			if item_id is String:
				var canonical_id := _migrate_shop_id(item_id, SHOP_SKIN_ID_MIGRATIONS)
				if not owned_shop_skin_ids.has(canonical_id):
					owned_shop_skin_ids.append(canonical_id)
	equipped_shop_weapon_id = _migrate_shop_id(String(data.get("equipped_shop_weapon_id", "")), SHOP_WEAPON_ID_MIGRATIONS)
	if not _is_owned_weapon_id(equipped_shop_weapon_id):
		equipped_shop_weapon_id = ""
	equipped_shop_equipment_id = String(data.get("equipped_shop_equipment_id", ""))
	if not owned_shop_equipment_ids.has(equipped_shop_equipment_id):
		equipped_shop_equipment_id = ""
	equipped_shop_skin_id = _migrate_shop_id(String(data.get("equipped_shop_skin_id", "")), SHOP_SKIN_ID_MIGRATIONS)
	if not owned_shop_skin_ids.has(equipped_shop_skin_id):
		equipped_shop_skin_id = ""
	var completed: Variant = data.get("completed_level_ids", [])
	if completed is Array:
		for level_id in completed:
			if level_id is String and _find_level_index(level_id) >= 0 and not completed_level_ids.has(level_id):
				completed_level_ids.append(level_id)
		for index in range(LEVELS.size()):
			if completed_level_ids.has(LEVELS[index]["id"]):
				highest_unlocked_index = maxi(highest_unlocked_index, mini(index + 1, LEVELS.size() - 1))

func get_levels() -> Array[Dictionary]:
	return LEVELS.duplicate(true)

func is_level_unlocked(level_id: String) -> bool:
	var index := _find_level_index(level_id)
	return index >= 0 and index <= highest_unlocked_index

func is_level_completed(level_id: String) -> bool:
	return completed_level_ids.has(level_id)

func get_highest_unlocked_scene() -> String:
	return String(LEVELS[highest_unlocked_index]["scene"])

func get_next_scene_after_completion(scene_path: String) -> String:
	for index in range(LEVELS.size()):
		if LEVELS[index]["completion_scene"] == scene_path:
			if index + 1 < LEVELS.size():
				return String(LEVELS[index + 1]["scene"])
			return "res://scenes/main_menu.tscn"
	return get_highest_unlocked_scene()

func get_completed_count() -> int:
	return completed_level_ids.size()

func _migrate_shop_id(item_id: String, migrations: Dictionary) -> String:
	return String(migrations.get(item_id, item_id))

func _is_owned_weapon_id(weapon_id: String) -> bool:
	if weapon_id.is_empty():
		return true
	if owned_shop_weapon_ids.has(weapon_id):
		return true
	return get_loot_item_count(weapon_id) > 0 and String(SHOP_ITEM_DATABASE.LOOT_ITEMS.get(weapon_id, {}).get("type", "")) == "weapon"

func award_coins(amount: int) -> void:
	if amount <= 0:
		return
	total_coins += amount
	_save_progress()

func buy_shop_potion(potion_id: String, price: int) -> bool:
	if potion_id.is_empty() or price < 0 or total_coins < price:
		return false
	total_coins -= price
	shop_potion_counts[potion_id] = int(shop_potion_counts.get(potion_id, 0)) + 1
	_save_progress()
	return true

func buy_shop_weapon(weapon_id: String, price: int) -> bool:
	if weapon_id.is_empty() or price < 0 or owned_shop_weapon_ids.has(weapon_id) or total_coins < price:
		return false
	total_coins -= price
	owned_shop_weapon_ids.append(weapon_id)
	_save_progress()
	return true

func buy_shop_skin(skin_id: String, price: int) -> bool:
	if skin_id.is_empty() or price < 0 or owned_shop_skin_ids.has(skin_id) or total_coins < price:
		return false
	total_coins -= price
	owned_shop_skin_ids.append(skin_id)
	_save_progress()
	return true

func buy_shop_equipment(equipment_id: String, price: int) -> bool:
	if equipment_id.is_empty() or price < 0 or owned_shop_equipment_ids.has(equipment_id) or total_coins < price:
		return false
	total_coins -= price
	owned_shop_equipment_ids.append(equipment_id)
	_save_progress()
	return true

func add_loot_item(item_id: String) -> bool:
	var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS.get(item_id, {})
	if definition.is_empty() or String(definition.get("source", "")) != "loot":
		return false
	var current_count := get_loot_item_count(item_id)
	if String(definition["type"]) == "weapon":
		if current_count > 0:
			return false
		loot_item_counts[item_id] = 1
	else:
		loot_item_counts[item_id] = current_count + 1
	_save_progress()
	return true

func get_loot_item_count(item_id: String) -> int:
	return int(loot_item_counts.get(item_id, 0))

func equip_shop_weapon(weapon_id: String) -> bool:
	if not _is_owned_weapon_id(weapon_id):
		return false
	equipped_shop_weapon_id = weapon_id
	_save_progress()
	return true

func equip_shop_equipment(equipment_id: String) -> bool:
	if not equipment_id.is_empty() and not owned_shop_equipment_ids.has(equipment_id):
		return false
	equipped_shop_equipment_id = equipment_id
	_save_progress()
	return true

func equip_shop_skin(skin_id: String) -> bool:
	if not skin_id.is_empty() and not owned_shop_skin_ids.has(skin_id):
		return false
	equipped_shop_skin_id = skin_id
	_save_progress()
	return true

func get_shop_potion_count(potion_id: String) -> int:
	return int(shop_potion_counts.get(potion_id, 0))

func consume_shop_potion(potion_id: String) -> bool:
	var quantity := get_shop_potion_count(potion_id)
	if quantity <= 0:
		return false
	if quantity == 1:
		shop_potion_counts.erase(potion_id)
	else:
		shop_potion_counts[potion_id] = quantity - 1
	_save_progress()
	return true

func consume_loot_item(item_id: String) -> bool:
	var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS.get(item_id, {})
	if definition.is_empty() or String(definition.get("type", "")) != "potion":
		return false
	var quantity := get_loot_item_count(item_id)
	if quantity <= 0:
		return false
	if quantity == 1:
		loot_item_counts.erase(item_id)
	else:
		loot_item_counts[item_id] = quantity - 1
	_save_progress()
	return true

func claim_level_reward(run_id: String, reward: int) -> bool:
	if run_id.is_empty() or claimed_level_reward_ids.has(run_id):
		return false
	claimed_level_reward_ids.append(run_id)
	award_coins(reward)
	return true

func reset_run_crystal_rewards() -> void:
	crystal_reward_this_run = 0

func get_crystal_reward_this_run() -> int:
	return crystal_reward_this_run

func claim_crystal_reward(crystal_id: String, wrong_answers: int) -> int:
	if crystal_id.is_empty() or claimed_crystal_reward_ids.has(crystal_id):
		return 0
	var reward := clampi(5 - maxi(0, wrong_answers), 0, 5)
	claimed_crystal_reward_ids.append(crystal_id)
	crystal_reward_this_run += reward
	award_coins(reward)
	return reward

func is_crystal_reward_claimed(crystal_id: String) -> bool:
	return claimed_crystal_reward_ids.has(crystal_id)

func complete_level_for_scene(scene_path: String) -> void:
	for index in range(LEVELS.size()):
		if LEVELS[index]["completion_scene"] != scene_path:
			continue
		var level_id: String = LEVELS[index]["id"]
		if not completed_level_ids.has(level_id):
			completed_level_ids.append(level_id)
		highest_unlocked_index = maxi(highest_unlocked_index, mini(index + 1, LEVELS.size() - 1))
		_save_progress()
		return

func _find_level_index(level_id: String) -> int:
	for index in range(LEVELS.size()):
		if LEVELS[index]["id"] == level_id:
			return index
	return -1

func _save_progress() -> void:
	var save_path := SAVE_PATH if save_path_override.is_empty() else save_path_override
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Tidak dapat menyimpan progres Dungeon of Logic: %s" % error_string(FileAccess.get_open_error()))
		return
	var data := {
		"version": 1,
		"highest_unlocked_index": highest_unlocked_index,
		"completed_level_ids": completed_level_ids,
		"total_coins": total_coins,
		"claimed_level_reward_ids": claimed_level_reward_ids,
		"claimed_crystal_reward_ids": claimed_crystal_reward_ids,
		"shop_potion_counts": shop_potion_counts,
		"loot_item_counts": loot_item_counts,
		"owned_shop_weapon_ids": owned_shop_weapon_ids,
		"owned_shop_equipment_ids": owned_shop_equipment_ids,
		"owned_shop_skin_ids": owned_shop_skin_ids,
		"equipped_shop_weapon_id": equipped_shop_weapon_id,
		"equipped_shop_equipment_id": equipped_shop_equipment_id,
		"equipped_shop_skin_id": equipped_shop_skin_id
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
