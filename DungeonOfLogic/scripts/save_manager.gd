extends Node

signal loadout_changed

const SAVE_PATH := "user://dungeon_of_logic_save.json"
const EXPLICIT_UNLOCK_SAVE_VERSION := 3
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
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
const LEGACY_ARMOR_SKINS := {
	"iron_armor": "skin_paladin",
	"shield": "skin_dark_knight",
	"golden_armor": "skin_angel_knight"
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
var claimed_crystal_reward_ids: Array[String] = []
var crystal_reward_this_run: int = 0
var shop_potion_counts: Dictionary = {}
var loot_item_counts: Dictionary = {}
var owned_shop_weapon_ids: Array[String] = []
var owned_shop_skin_ids: Array[String] = []
var equipped_shop_weapon_id: String = ""
var equipped_shop_skin_id: String = ""
var selected_playable_hero_id: String = ""
var save_path_override: String = ""

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	highest_unlocked_index = 0
	completed_level_ids.clear()
	total_coins = 0
	claimed_crystal_reward_ids.clear()
	crystal_reward_this_run = 0
	shop_potion_counts.clear()
	loot_item_counts.clear()
	owned_shop_weapon_ids.clear()
	owned_shop_skin_ids.clear()
	equipped_shop_weapon_id = ""
	equipped_shop_skin_id = ""
	selected_playable_hero_id = ""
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
	equipped_shop_skin_id = _migrate_shop_id(String(data.get("equipped_shop_skin_id", "")), SHOP_SKIN_ID_MIGRATIONS)
	if not owned_shop_skin_ids.has(equipped_shop_skin_id):
		equipped_shop_skin_id = ""
	_migrate_legacy_armor(data)
	var completed: Variant = data.get("completed_level_ids", [])
	if completed is Array:
		for level_id in completed:
			if level_id is String and _find_level_index(level_id) >= 0 and not completed_level_ids.has(level_id):
				completed_level_ids.append(level_id)
	if int(data.get("version", 1)) < EXPLICIT_UNLOCK_SAVE_VERSION or not data.has("highest_unlocked_index"):
		for index in range(LEVELS.size()):
			if completed_level_ids.has(LEVELS[index]["id"]):
				highest_unlocked_index = maxi(highest_unlocked_index, mini(index + 1, LEVELS.size() - 1))
	var saved_hero_id := String(data.get("selected_playable_hero_id", ""))
	if is_playable_hero_unlocked(saved_hero_id):
		selected_playable_hero_id = saved_hero_id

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

func _migrate_legacy_armor(data: Dictionary) -> void:
	var saved_equipment: Variant = data.get("owned_shop_equipment_ids", [])
	if not saved_equipment is Array:
		saved_equipment = []
	var equipped_armor_id := String(data.get("equipped_shop_equipment_id", ""))
	if not equipped_armor_id.is_empty() and not saved_equipment.has(equipped_armor_id):
		saved_equipment.append(equipped_armor_id)
	var equipped_skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(equipped_shop_skin_id, {})
	for armor_id in saved_equipment:
		var skin_id := String(LEGACY_ARMOR_SKINS.get(String(armor_id), ""))
		if skin_id.is_empty():
			continue
		if not owned_shop_skin_ids.has(skin_id):
			owned_shop_skin_ids.append(skin_id)
		var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS[skin_id]
		if String(armor_id) == equipped_armor_id and int(skin["defense"]) > int(equipped_skin.get("defense", 0)):
			equipped_shop_skin_id = skin_id
			equipped_skin = skin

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

func buy_shop_skin(skin_id: String, price: int, equip_after_purchase: bool = false) -> bool:
	if not SHOP_ITEM_DATABASE.CHARACTER_ITEMS.has(skin_id) or price < 0 or owned_shop_skin_ids.has(skin_id) or total_coins < price:
		return false
	total_coins -= price
	owned_shop_skin_ids.append(skin_id)
	if equip_after_purchase:
		return equip_shop_skin(skin_id)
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

func get_owned_equipment(kind: String) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	match kind:
		"weapon":
			for item_id in owned_shop_weapon_ids:
				if SHOP_ITEM_DATABASE.WEAPON_ITEMS.has(item_id):
					items.append(_equipment_entry(item_id, SHOP_ITEM_DATABASE.WEAPON_ITEMS[item_id]))
			for item_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
				var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
				if definition["type"] == "weapon" and get_loot_item_count(item_id) > 0:
					items.append(_equipment_entry(item_id, definition))
		"skin":
			for item_id in owned_shop_skin_ids:
				if SHOP_ITEM_DATABASE.CHARACTER_ITEMS.has(item_id):
					items.append(_equipment_entry(item_id, SHOP_ITEM_DATABASE.CHARACTER_ITEMS[item_id]))
			for hero in PLAYABLE_HERO_DATABASE.get_playable_heroes():
				if not is_playable_hero_unlocked(String(hero["id"])):
					continue
				hero["type"] = "skin"
				hero["icon"] = hero["portrait"]
				items.append(hero)
	return items

func _equipment_entry(item_id: String, definition: Dictionary) -> Dictionary:
	var item := definition.duplicate()
	item["id"] = item_id
	return item

func is_playable_hero_unlocked(hero_id: String) -> bool:
	var hero := PLAYABLE_HERO_DATABASE.get_hero(hero_id)
	if hero.is_empty():
		return false
	var required_level := String(hero.get("required_completed_level", ""))
	return required_level.is_empty() or is_level_completed(required_level)

func get_active_skin_id() -> String:
	return selected_playable_hero_id if is_playable_hero_unlocked(selected_playable_hero_id) else equipped_shop_skin_id

func get_active_weapon_id() -> String:
	return equipped_shop_weapon_id

func equip_shop_weapon(weapon_id: String) -> bool:
	if not _is_owned_weapon_id(weapon_id):
		return false
	if equipped_shop_weapon_id == weapon_id:
		return true
	equipped_shop_weapon_id = weapon_id
	_save_progress()
	loadout_changed.emit()
	return true

func equip_shop_skin(skin_id: String) -> bool:
	if not skin_id.is_empty() and not owned_shop_skin_ids.has(skin_id):
		return false
	if equipped_shop_skin_id == skin_id and selected_playable_hero_id.is_empty():
		return true
	equipped_shop_skin_id = skin_id
	selected_playable_hero_id = ""
	_save_progress()
	loadout_changed.emit()
	return true

func select_playable_hero(hero_id: String) -> bool:
	if not hero_id.is_empty() and not is_playable_hero_unlocked(hero_id):
		return false
	if selected_playable_hero_id == hero_id:
		return true
	selected_playable_hero_id = hero_id
	_save_progress()
	loadout_changed.emit()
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

func complete_level_for_scene(scene_path: String, reward: int = 0) -> int:
	for index in range(LEVELS.size()):
		if LEVELS[index]["completion_scene"] != scene_path:
			continue
		var level_id: String = LEVELS[index]["id"]
		if not completed_level_ids.has(level_id):
			completed_level_ids.append(level_id)
		highest_unlocked_index = maxi(highest_unlocked_index, mini(index + 1, LEVELS.size() - 1))
		var earned_coins := maxi(0, reward)
		total_coins += earned_coins
		_save_progress()
		return earned_coins
	return 0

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
		"version": EXPLICIT_UNLOCK_SAVE_VERSION,
		"highest_unlocked_index": highest_unlocked_index,
		"completed_level_ids": completed_level_ids,
		"total_coins": total_coins,
		"claimed_crystal_reward_ids": claimed_crystal_reward_ids,
		"shop_potion_counts": shop_potion_counts,
		"loot_item_counts": loot_item_counts,
		"owned_shop_weapon_ids": owned_shop_weapon_ids,
		"owned_shop_skin_ids": owned_shop_skin_ids,
		"equipped_shop_weapon_id": equipped_shop_weapon_id,
		"equipped_shop_skin_id": equipped_shop_skin_id,
		"selected_playable_hero_id": selected_playable_hero_id
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
