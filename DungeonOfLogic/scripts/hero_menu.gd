extends Control

const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const DEFAULT_HERO_PREVIEW: Texture2D = preload("res://assets/Player/knight_shop_front.tres")

var selected_slot: String = "skin"
var selected_candidate: Dictionary = {}

@onready var coin_label: Label = $Header/CoinBalance
@onready var artwork_material: ShaderMaterial = $Background.material as ShaderMaterial
@onready var preview: TextureRect = $HeroPanel/HeroPreview
@onready var current_skin_label: Label = $Slots/CurrentSkin
@onready var current_weapon_label: Label = $Slots/CurrentWeapon
@onready var candidate_list: VBoxContainer = $Choices/Scroll/CandidateList
@onready var choice_name: Label = $ChoiceDetails/ItemName
@onready var choice_description: Label = $ChoiceDetails/ItemDescription
@onready var choice_stats: Label = $ChoiceDetails/ItemStats
@onready var apply_button: Button = $ChoiceDetails/ApplyButton

func _ready() -> void:
	$Slots/SkinSlot.pressed.connect(_select_slot.bind("skin"))
	$Slots/WeaponSlot.pressed.connect(_select_slot.bind("weapon"))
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
	coin_label.text = str(int(save_manager.total_coins))
	coin_label.add_theme_font_size_override("font_size", clampi(floori(74.0 / coin_label.text.length()), 8, 17))
	artwork_material.set_shader_parameter("active_tab", 0 if selected_slot == "skin" else 1)
	_refresh_slots(save_manager)
	_refresh_stats(save_manager)
	_refresh_candidates(save_manager)

func _refresh_slots(save_manager: Node) -> void:
	var skin_id: String = save_manager.get_active_skin_id()
	var hero := PLAYABLE_HERO_DATABASE.get_hero(skin_id)
	var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(skin_id, {}) if hero.is_empty() else hero
	current_skin_label.text = "Default" if skin_id.is_empty() else String(skin.get("name", "Skin tidak dikenal"))
	_set_preview_for_skin(skin_id)

	var weapon_id := String(save_manager.equipped_shop_weapon_id)
	var weapon := _get_item_definition(weapon_id, "weapon")
	var saved_weapon_name := String(weapon.get("name", "Kosong"))
	current_weapon_label.text = saved_weapon_name
	if not hero.is_empty():
		current_weapon_label.text = "%s (Ksatria)" % saved_weapon_name if selected_slot == "weapon" else "Holy Sword"

func _refresh_stats(save_manager: Node) -> void:
	var hero_id := String(save_manager.selected_playable_hero_id)
	if PLAYABLE_HERO_DATABASE.has_hero(hero_id):
		var hero: Dictionary = PLAYABLE_HERO_DATABASE.get_hero(hero_id)
		$Stats/TotalStats.text = "HP %d   ·   ATK %d   ·   DEF %d" % [
			int(hero["max_hp"]),
			int(hero["attack_damage"]),
			int(hero["defense"])
		]
		return
	var weapon := _get_item_definition(String(save_manager.equipped_shop_weapon_id), "weapon")
	var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(String(save_manager.equipped_shop_skin_id), {})
	var attack := Player.calculate_attack_damage(Player.BASE_ATTACK_DAMAGE, int(weapon.get("attack", 0)))
	var defense := Player.calculate_defense_bonus(int(skin.get("defense", 0)))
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

	var preferred_id := String(selected_candidate.get("id", _equipped_id(save_manager)))
	selected_candidate = candidates[0]
	for candidate in candidates:
		if String(candidate["id"]) == preferred_id:
			selected_candidate = candidate
			break

	for candidate in candidates:
		var button := Button.new()
		button.custom_minimum_size = Vector2(170.0, 30.0)
		button.text = String(candidate["name"])
		button.tooltip_text = String(candidate.get("description", ""))
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 10)
		var is_selected := String(candidate["id"]) == String(selected_candidate.get("id", ""))
		button.add_theme_color_override("font_color", Color(0.52, 0.91, 1.0) if is_selected else Color(0.94, 0.96, 1.0))
		button.toggle_mode = true
		button.set_meta("candidate_id", String(candidate["id"]))
		button.set_pressed_no_signal(String(candidate["id"]) == String(selected_candidate.get("id", "")))
		button.pressed.connect(_select_candidate.bind(candidate.duplicate(true)))
		candidate_list.add_child(button)
	if selected_slot == "skin":
		_set_preview_for_skin(String(selected_candidate["id"]))
	_update_choice_details(save_manager)

func _get_candidates(save_manager: Node) -> Array[Dictionary]:
	return save_manager.get_owned_equipment(selected_slot)

func _equipped_id(save_manager: Node) -> String:
	match selected_slot:
		"skin":
			return save_manager.get_active_skin_id()
		"weapon":
			return String(save_manager.equipped_shop_weapon_id)
	return ""

func _select_candidate(candidate: Dictionary) -> void:
	selected_candidate = candidate
	if selected_slot == "skin":
		_set_preview_for_skin(String(candidate["id"]))
	for child in candidate_list.get_children():
		var button := child as Button
		var is_selected := String(button.get_meta("candidate_id", "")) == String(candidate["id"])
		button.set_pressed_no_signal(is_selected)
		button.add_theme_color_override("font_color", Color(0.52, 0.91, 1.0) if is_selected else Color(0.94, 0.96, 1.0))
	_update_choice_details(get_node("/root/SaveManager"))

func _set_preview_for_skin(skin_id: String) -> void:
	if PLAYABLE_HERO_DATABASE.has_hero(skin_id):
		preview.texture = load(PLAYABLE_HERO_DATABASE.get_portrait_path(skin_id)) as Texture2D
		return
	if skin_id.is_empty():
		preview.texture = DEFAULT_HERO_PREVIEW
		return
	if skin_id == PLAYABLE_HERO_DATABASE.DARK_KNIGHT_SKIN_ID:
		preview.texture = load(PLAYABLE_HERO_DATABASE.DARK_KNIGHT_FRAME_DIRECTORY + "/tampilan_kanan_01.png") as Texture2D
		return
	var definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(skin_id, {})
	var views := load(String(definition.get("views", ""))) as SpriteFrames
	if views == null:
		preview.texture = DEFAULT_HERO_PREVIEW
		return
	if views.has_animation(&"down") and views.get_frame_count(&"down") > 0:
		preview.texture = views.get_frame_texture(&"down", 0)
	else:
		preview.texture = DEFAULT_HERO_PREVIEW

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
	choice_stats.text = SHOP_ITEM_DATABASE.get_equipment_stats(selected_candidate)
	if bool(selected_candidate.get("free", false)):
		var is_active_hero := item_id == _equipped_id(save_manager)
		apply_button.text = "Dipakai" if is_active_hero else "Gunakan"
		apply_button.disabled = is_active_hero
	else:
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
			if bool(selected_candidate.get("free", false)):
				success = save_manager.select_playable_hero("" if should_unequip else item_id)
			else:
				if not should_unequip:
					success = save_manager.select_playable_hero("")
				if success or should_unequip:
					success = save_manager.equip_shop_skin("" if should_unequip else item_id)
		"weapon":
			success = save_manager.equip_shop_weapon("" if should_unequip else item_id)
	if not success:
		push_error("Tidak dapat mengubah perlengkapan: " + item_id)
		return
	selected_candidate.clear()
	_refresh()

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
