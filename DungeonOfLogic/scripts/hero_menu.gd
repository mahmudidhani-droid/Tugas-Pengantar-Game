extends Control

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const DEFAULT_HERO_PREVIEW := "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/01_Player_Character_Animations/01_Player_Character_Animations_sprite_001.png"
const EQUIP_SLOTS := ["skin", "weapon", "armor"]

var selected_slot: String = "skin"
var selected_candidate: Dictionary = {}

@onready var coin_label: Label = $Header/CoinBalance
@onready var preview: TextureRect = $HeroPanel/HeroPreview
@onready var current_skin_label: Label = $Slots/CurrentSkin
@onready var current_weapon_label: Label = $Slots/CurrentWeapon
@onready var current_armor_label: Label = $Slots/CurrentArmor
@onready var candidate_list: VBoxContainer = $Choices/Scroll/CandidateList
@onready var choice_name: Label = $ChoiceDetails/ItemName
@onready var choice_description: Label = $ChoiceDetails/ItemDescription
@onready var choice_stats: Label = $ChoiceDetails/ItemStats
@onready var apply_button: Button = $ChoiceDetails/ApplyButton

func _ready() -> void:
	$Slots/SkinSlot.pressed.connect(_select_slot.bind("skin"))
	$Slots/WeaponSlot.pressed.connect(_select_slot.bind("weapon"))
	$Slots/ArmorSlot.pressed.connect(_select_slot.bind("armor"))
	apply_button.pressed.connect(_apply_selected_candidate)
	$Footer/BackButton.pressed.connect(_return_to_menu)
	_refresh()
	$Slots/SkinSlot.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_menu()
		get_viewport().set_input_as_handled()

func _select_slot(slot: String) -> void:
	selected_slot = slot
	selected_candidate.clear()
	_refresh()

func _refresh() -> void:
	var save_manager := get_node("/root/SaveManager")
	coin_label.text = "Koin: %d" % int(save_manager.total_coins)
	_refresh_slots(save_manager)
	_refresh_stats(save_manager)
	_refresh_candidates(save_manager)

func _refresh_slots(save_manager: Node) -> void:
	var skin_id := String(save_manager.equipped_shop_skin_id)
	if skin_id.is_empty():
		current_skin_label.text = "Default"
		preview.texture = load(DEFAULT_HERO_PREVIEW) as Texture2D
	else:
		var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(skin_id, {})
		if skin.is_empty():
			current_skin_label.text = "Skin tidak dikenal"
			preview.texture = load(DEFAULT_HERO_PREVIEW) as Texture2D
		else:
			current_skin_label.text = String(skin["name"])
			preview.texture = load(String(skin["icon"])) as Texture2D

	var weapon_id := String(save_manager.equipped_shop_weapon_id)
	var weapon := _get_item_definition(weapon_id, "weapon")
	current_weapon_label.text = String(weapon.get("name", "Kosong"))

	var armor_id := String(save_manager.equipped_shop_equipment_id)
	var armor: Dictionary = SHOP_ITEM_DATABASE.EQUIPMENT_ITEMS.get(armor_id, {})
	current_armor_label.text = String(armor.get("name", "Kosong · belum ada armor"))

func _refresh_stats(save_manager: Node) -> void:
	var weapon := _get_item_definition(String(save_manager.equipped_shop_weapon_id), "weapon")
	var armor: Dictionary = SHOP_ITEM_DATABASE.EQUIPMENT_ITEMS.get(String(save_manager.equipped_shop_equipment_id), {})
	var attack := Player.calculate_attack_damage(Player.BASE_ATTACK_DAMAGE, int(weapon.get("attack", 0)))
	var defense := Player.calculate_defense_bonus(int(armor.get("defense", 0)))
	$Stats/TotalStats.text = "HP %d   ·   ATK %d   ·   DEF %d" % [Player.DEFAULT_MAX_HP, attack, defense]

func _refresh_candidates(save_manager: Node) -> void:
	for child in candidate_list.get_children():
		candidate_list.remove_child(child)
		child.queue_free()
	var candidates := _get_candidates(save_manager)
	$Choices/EmptyChoices.visible = candidates.is_empty()
	$Choices/Scroll.visible = not candidates.is_empty()
	if candidates.is_empty():
		selected_candidate.clear()
		_update_choice_details(save_manager)
		return

	var active_id := _equipped_id(save_manager)
	if selected_candidate.is_empty() or not _has_candidate(candidates, String(selected_candidate.get("id", ""))):
		for candidate in candidates:
			if String(candidate["id"]) == active_id:
				selected_candidate = candidate
				break
		if selected_candidate.is_empty():
			selected_candidate = candidates[0]

	for candidate in candidates:
		var button := Button.new()
		button.custom_minimum_size = Vector2(158.0, 34.0)
		button.text = String(candidate["name"])
		button.tooltip_text = String(candidate.get("description", ""))
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 10)
		button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
		button.add_theme_stylebox_override("normal", $Choices.get_theme_stylebox("panel"))
		button.add_theme_stylebox_override("hover", $Choices.get_theme_stylebox("panel"))
		button.add_theme_stylebox_override("pressed", $Choices.get_theme_stylebox("panel"))
		button.pressed.connect(_select_candidate.bind(candidate.duplicate(true)))
		candidate_list.add_child(button)
	_update_choice_details(save_manager)

func _get_candidates(save_manager: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match selected_slot:
		"skin":
			for item_id in save_manager.owned_shop_skin_ids:
				var definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(item_id, {})
				if not definition.is_empty():
					result.append(_make_candidate(String(item_id), definition))
		"weapon":
			for item_id in save_manager.owned_shop_weapon_ids:
				var definition: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS.get(item_id, {})
				if not definition.is_empty():
					result.append(_make_candidate(String(item_id), definition))
			for item_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
				var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[item_id]
				if String(definition["type"]) == "weapon" and save_manager.get_loot_item_count(String(item_id)) > 0:
					result.append(_make_candidate(String(item_id), definition))
		"armor":
			for item_id in save_manager.owned_shop_equipment_ids:
				var definition: Dictionary = SHOP_ITEM_DATABASE.EQUIPMENT_ITEMS.get(item_id, {})
				if not definition.is_empty():
					result.append(_make_candidate(String(item_id), definition))
	return result

func _make_candidate(item_id: String, definition: Dictionary) -> Dictionary:
	var candidate := definition.duplicate(true)
	candidate["id"] = item_id
	return candidate

func _has_candidate(candidates: Array[Dictionary], item_id: String) -> bool:
	for candidate in candidates:
		if String(candidate["id"]) == item_id:
			return true
	return false

func _equipped_id(save_manager: Node) -> String:
	match selected_slot:
		"skin":
			return String(save_manager.equipped_shop_skin_id)
		"weapon":
			return String(save_manager.equipped_shop_weapon_id)
		"armor":
			return String(save_manager.equipped_shop_equipment_id)
	return ""

func _select_candidate(candidate: Dictionary) -> void:
	selected_candidate = candidate
	_update_choice_details(get_node("/root/SaveManager"))

func _update_choice_details(save_manager: Node) -> void:
	var has_candidate := not selected_candidate.is_empty()
	$ChoiceDetails/EmptyDetail.visible = not has_candidate
	choice_name.visible = has_candidate
	choice_description.visible = has_candidate
	choice_stats.visible = has_candidate
	apply_button.disabled = not has_candidate
	if not has_candidate:
		apply_button.text = "Pasang"
		return
	var item_id := String(selected_candidate["id"])
	choice_name.text = String(selected_candidate["name"])
	choice_description.text = String(selected_candidate.get("description", ""))
	match selected_slot:
		"weapon":
			choice_stats.text = "ATK +%d  ·  %s" % [int(selected_candidate["attack"]), String(selected_candidate.get("rarity", "Senjata"))]
		"armor":
			choice_stats.text = "DEF +%d" % int(selected_candidate["defense"])
		"skin":
			choice_stats.text = "Kosmetik  ·  ATK +0  ·  DEF +0"
	apply_button.text = "Lepas" if item_id == _equipped_id(save_manager) else "Pasang"

func _get_item_definition(item_id: String, kind: String) -> Dictionary:
	if item_id.is_empty():
		return {}
	if kind == "weapon":
		var shop_weapon: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS.get(item_id, {})
		if not shop_weapon.is_empty():
			return shop_weapon
		var loot_weapon: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS.get(item_id, {})
		if String(loot_weapon.get("type", "")) == "weapon":
			return loot_weapon
	return {}

func _apply_selected_candidate() -> void:
	if selected_candidate.is_empty():
		return
	var save_manager := get_node("/root/SaveManager")
	var item_id := String(selected_candidate["id"])
	var should_unequip := item_id == _equipped_id(save_manager)
	var success := false
	match selected_slot:
		"skin":
			success = save_manager.equip_shop_skin("" if should_unequip else item_id)
		"weapon":
			success = save_manager.equip_shop_weapon("" if should_unequip else item_id)
		"armor":
			success = save_manager.equip_shop_equipment("" if should_unequip else item_id)
	if not success:
		push_error("Tidak dapat mengubah perlengkapan: " + item_id)
		return
	selected_candidate.clear()
	_refresh()

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
