extends RefCounted

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")

enum ItemKind { EQUIPMENT, CONSUMABLE, QUEST }
enum AttackMotion { UNARMED, SLASH, THRUST, CAST }

const CHIP_NAME := "Chip NAND"
const CHIP := {
	"name": CHIP_NAME,
	"kind": ItemKind.QUEST,
	"icon": preload("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/04_UI_Icons_and_Items/04_UI_Icons_and_Items_sprite_030.png")
}

const EQUIPMENT: Array[Dictionary] = [
	{"id": "loot_algorithm_sword", "weight": 35},
	{"id": "loot_xor_staff", "weight": 35},
	{"id": "loot_and_spear", "weight": 20},
	{"id": "loot_nor_sword", "weight": 10}
]

const SUPPLIES: Array[Dictionary] = [
	{"id": "loot_small_potion", "weight": 45},
	{"id": "loot_healing_potion", "weight": 25},
	{"id": "loot_elixir", "weight": 10},
	{"weight": 20}
]

static func roll_guard_loot() -> Array[Dictionary]:
	var weapon_roll := _roll_weighted(EQUIPMENT)
	var items: Array[Dictionary] = [_make_runtime_item(String(weapon_roll["id"]), ItemKind.EQUIPMENT), CHIP.duplicate(true)]
	var supply := _roll_weighted(SUPPLIES)
	if supply.has("id"):
		items.append(_make_runtime_item(String(supply["id"]), ItemKind.CONSUMABLE))
	return items

static func _make_runtime_item(item_id: String, kind: ItemKind) -> Dictionary:
	var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS.get(item_id, {})
	if definition.is_empty():
		push_error("Definisi loot tidak ditemukan: " + item_id)
		return {}
	var item := definition.duplicate(true)
	item["kind"] = kind
	item["loot_id"] = item_id
	item["icon"] = load(String(definition["icon"]))
	item.erase("price")
	item.erase("source")
	item.erase("type")
	return item

static func _roll_weighted(entries: Array[Dictionary]) -> Dictionary:
	var total_weight := 0
	for entry in entries:
		total_weight += int(entry["weight"])

	var roll := randi_range(1, total_weight)
	for entry in entries:
		roll -= int(entry["weight"])
		if roll <= 0:
			return entry
	return {}
