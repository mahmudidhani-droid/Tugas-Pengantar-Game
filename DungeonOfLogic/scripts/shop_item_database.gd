extends RefCounted

const POTION_ITEMS := {
	"small": {
		"name": "Small Potion",
		"description": "Ramuan kecil untuk memulihkan HP.",
		"price": 30,
		"heal": 20,
		"type": "potion",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/potions_ui/01_small_potion.png"
	},
	"medium": {
		"name": "Medium Potion",
		"description": "Ramuan sedang untuk memulihkan HP.",
		"price": 60,
		"heal": 50,
		"type": "potion",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/potions_ui/02_medium_potion.png"
	},
	"large": {
		"name": "Large Potion",
		"description": "Ramuan besar untuk memulihkan HP.",
		"price": 100,
		"heal": 100,
		"type": "potion",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/potions_ui/03_large_potion.png"
	}
}

const WEAPON_ITEMS := {
	"weapon_iron": {
		"name": "Iron Sword",
		"description": "Pedang besi dasar dengan pancaran sihir biru.",
		"price": 30,
		"attack": 10,
		"rarity": "Basic",
		"type": "weapon",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/iron_sword.png"
	},
	"weapon_flame": {
		"name": "Flame Sword",
		"description": "Pedang api dengan energi panas membara.",
		"price": 150,
		"attack": 20,
		"rarity": "Rare",
		"type": "weapon",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/flame_sword.png"
	},
	"weapon_frost": {
		"name": "Frost Sword",
		"description": "Pedang es dengan energi kristal dingin.",
		"price": 300,
		"attack": 30,
		"rarity": "Epic",
		"type": "weapon",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/frost_sword.png"
	},
	"weapon_thunder": {
		"name": "Thunder Sword",
		"description": "Pedang petir dengan energi listrik ungu.",
		"price": 500,
		"attack": 40,
		"rarity": "Legend",
		"type": "weapon",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/thunder_sword.png"
	},
	"weapon_holy": {
		"name": "Holy Sword",
		"description": "Pedang suci dengan energi surgawi.",
		"price": 750,
		"attack": 50,
		"rarity": "Mythic",
		"type": "weapon",
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/holy_sword.png"
	}
}

const EQUIPMENT_ITEMS := {
	"iron_armor": {
		"name": "Iron Armor",
		"description": "Zirah besi kokoh untuk menahan serangan.",
		"price": 150,
		"defense": 10,
		"type": "equipment",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_012.png"
	},
	"golden_armor": {
		"name": "Golden Armor",
		"description": "Zirah emas berkualitas tinggi dengan perlindungan kuat.",
		"price": 350,
		"defense": 25,
		"type": "equipment",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_015.png"
	},
	"shield": {
		"name": "Shield",
		"description": "Perisai yang mengurangi damage masuk.",
		"price": 250,
		"defense": 15,
		"type": "equipment",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_014.png"
	}
}

const CHARACTER_ITEMS := {
	"skin_knight": {
		"name": "Knight Skin",
		"description": "Ksatria muda dengan zirah biru yang tangguh.",
		"price": 50,
		"type": "skin",
		"default_owned": true,
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/characters/01_knight.png"
	},
	"skin_paladin": {
		"name": "Paladin Skin",
		"description": "Ksatria suci dengan zirah putih dan emas.",
		"price": 200,
		"type": "skin",
		"default_owned": false,
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/characters/02_paladin.png"
	},
	"skin_dark_knight": {
		"name": "Dark Knight Skin",
		"description": "Ksatria kegelapan dengan zirah hitam merah.",
		"price": 300,
		"type": "skin",
		"default_owned": false,
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/characters/03_dark_knight.png"
	},
	"skin_mage_knight": {
		"name": "Mage Knight Skin",
		"description": "Ksatria sihir dengan energi magis ungu.",
		"price": 400,
		"type": "skin",
		"default_owned": false,
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/characters/04_mage_knight.png"
	},
	"skin_angel_knight": {
		"name": "Angel Knight Skin",
		"description": "Ksatria malaikat dengan sayap dan zirah emas.",
		"price": 500,
		"type": "skin",
		"default_owned": false,
		"icon": "res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/characters/05_angel_knight.png"
	}
}

const LOOT_ITEMS := {
	"loot_algorithm_sword": {
		"name": "Pedang Algoritma",
		"description": "Senjata penjaga dengan daya serang tinggi.",
		"price": 0,
		"attack": 25,
		"heal": 30,
		"attack_motion": 1,
		"sprite_angle": -52.0,
		"rarity": "Loot Penjaga",
		"type": "weapon",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_002.png"
	},
	"loot_xor_staff": {
		"name": "Tongkat XOR",
		"description": "Tongkat sihir yang menggunakan kekuatan XOR.",
		"price": 0,
		"attack": 18,
		"heal": 0,
		"attack_motion": 3,
		"sprite_angle": -62.0,
		"rarity": "Loot Penjaga",
		"type": "weapon",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_004.png"
	},
	"loot_and_spear": {
		"name": "Tombak AND",
		"description": "Tombak penjaga yang kokoh dan kuat.",
		"price": 0,
		"attack": 30,
		"heal": 0,
		"attack_motion": 2,
		"sprite_angle": -54.0,
		"rarity": "Loot Penjaga",
		"type": "weapon",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_009.png"
	},
	"loot_nor_sword": {
		"name": "Pedang NOR",
		"description": "Pedang langka dengan tebasan berat.",
		"price": 0,
		"attack": 35,
		"heal": 0,
		"attack_motion": 1,
		"sprite_angle": -53.0,
		"rarity": "Loot Penjaga",
		"type": "weapon",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/05_Equipment_and_Accessories/05_Equipment_and_Accessories_sprite_010.png"
	},
	"loot_small_potion": {
		"name": "Ramuan Kecil",
		"description": "Ramuan loot untuk memulihkan 20 HP.",
		"price": 0,
		"heal": 20,
		"rarity": "Loot Penjaga",
		"type": "potion",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/04_UI_Icons_and_Items/04_UI_Icons_and_Items_sprite_039.png"
	},
	"loot_healing_potion": {
		"name": "Ramuan Penyembuh",
		"description": "Ramuan loot untuk memulihkan 35 HP.",
		"price": 0,
		"heal": 35,
		"rarity": "Loot Penjaga",
		"type": "potion",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/04_UI_Icons_and_Items/04_UI_Icons_and_Items_sprite_024.png"
	},
	"loot_elixir": {
		"name": "Eliksir Pemulihan",
		"description": "Eliksir loot untuk memulihkan 60 HP.",
		"price": 0,
		"heal": 60,
		"rarity": "Loot Penjaga",
		"type": "potion",
		"source": "loot",
		"icon": "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/04_UI_Icons_and_Items/04_UI_Icons_and_Items_sprite_007.png"
	}
}

const CATEGORY_ITEMS := {
	"Potion": POTION_ITEMS,
	"Weapon": WEAPON_ITEMS,
	"Skin / Karakter": CHARACTER_ITEMS
}

const CATEGORIES := ["Potion", "Weapon", "Skin / Karakter"]

static func get_category_items(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var items: Dictionary = CATEGORY_ITEMS.get(category, {})
	for item_id in items:
		var item: Dictionary = items[item_id].duplicate(true)
		item["id"] = String(item_id)
		item["kind"] = String(item.get("type", ""))
		match String(item["kind"]):
			"potion":
				item["effect"] = "+%d HP" % int(item["heal"])
			"weapon":
				item["effect"] = "+%d ATK · %s" % [int(item["attack"]), String(item["rarity"])]
			"equipment":
				item["effect"] = "+%d DEF" % int(item["defense"])
			"skin":
				var skin_type := "Default" if bool(item.get("default_owned", false)) else "Skin"
				item["effect"] = "ATK +0 · DEF +0 · %s" % skin_type
		result.append(item)
	return result
