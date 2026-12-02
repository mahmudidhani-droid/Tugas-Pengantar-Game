extends CharacterBody2D
class_name Player

signal stats_changed(hp: int, max_hp: int, atk: int, defense: int)
signal show_message(title: String, text: String)

const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const ATTACK_VISUAL := preload("res://scripts/player_attack_visual.gd")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const ATTACK_DURATION := 0.2
const DEFAULT_MAX_HP := 100
const BASE_ATTACK_DAMAGE := 25
const MAX_DEFENSE_BONUS := 75

static var saved_hp: int = 100
static var saved_equipped_weapon: String = ""
static var saved_equipped_armor: String = ""
static var saved_inventory: Dictionary[String, Dictionary] = {}
static var level_start_progress: Dictionary = {}

@export var speed: float = 125.0
@export var max_hp: int = DEFAULT_MAX_HP
@export var base_attack_damage: int = BASE_ATTACK_DAMAGE
@export var room_bounds: Rect2 = Rect2(34.0, 34.0, 572.0, 286.0)

var current_hp: int = 100
var is_attacking: bool = false
var is_knocked_out: bool = false
var controls_enabled: bool = true
var inventory: Dictionary[String, Dictionary] = {}
var equipped_weapon: String = ""
var equipped_armor: String = ""
var attack_damage: int:
	get:
		var weapon: Dictionary = inventory.get(equipped_weapon, {})
		return calculate_attack_damage(base_attack_damage, int(weapon.get("attack", 0)))
var defense_bonus: int:
	get:
		var armor: Dictionary = inventory.get(equipped_armor, {})
		return calculate_defense_bonus(int(armor.get("defense", 0)))
var facing_direction: Vector2 = Vector2.RIGHT

var walk_frames: Array[Texture2D] = [
	preload("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/01_Player_Character_Animations/01_Player_Character_Animations_sprite_001.png"),
	preload("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/01_Player_Character_Animations/01_Player_Character_Animations_sprite_002.png"),
	preload("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/01_Player_Character_Animations/01_Player_Character_Animations_sprite_003.png"),
	preload("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/01_Player_Character_Animations/01_Player_Character_Animations_sprite_004.png")
]
var anim_timer: float = 0.0
var anim_index: int = 0
var hinted_switch: LogicSwitch
var attack_animation: Tween
var active_skin_texture: Texture2D
var default_sprite_scale: Vector2

@onready var interaction_zone: Area2D = $InteractionZone
@onready var attack_zone: Area2D = $AttackZone
@onready var attack_visual: ATTACK_VISUAL = $AttackVisual
@onready var sprite: Sprite2D = $Sprite2D
@onready var attack_sfx: AudioStreamPlayer = $AttackSFX

static func calculate_attack_damage(base_damage: int, weapon_attack: int) -> int:
	return base_damage + weapon_attack

static func calculate_defense_bonus(armor_defense: int) -> int:
	return clampi(armor_defense, 0, MAX_DEFENSE_BONUS)

static func reset_progress() -> void:
	saved_hp = 100
	saved_equipped_weapon = ""
	saved_equipped_armor = ""
	saved_inventory.clear()
	level_start_progress.clear()

static func restore_level_start_progress(scene_path: String) -> void:
	if not level_start_progress.has(scene_path):
		return
	var snapshot: Dictionary = level_start_progress[scene_path]
	saved_hp = int(snapshot["hp"])
	saved_equipped_weapon = snapshot["equipped_weapon"]
	saved_equipped_armor = String(snapshot.get("equipped_armor", ""))
	saved_inventory = snapshot["inventory"].duplicate(true)

func _ready() -> void:
	add_to_group("player")
	current_hp = saved_hp
	inventory = saved_inventory.duplicate(true)
	equipped_weapon = saved_equipped_weapon
	equipped_armor = saved_equipped_armor
	default_sprite_scale = sprite.scale
	_apply_saved_shop_items()
	var current_scene := get_tree().current_scene
	if current_scene and not level_start_progress.has(current_scene.scene_file_path):
		level_start_progress[current_scene.scene_file_path] = {
			"hp": saved_hp,
			"equipped_weapon": saved_equipped_weapon,
			"equipped_armor": saved_equipped_armor,
			"inventory": saved_inventory.duplicate(true)
		}
	emit_stats()

func _physics_process(delta: float) -> void:
	if not controls_enabled or is_knocked_out:
		velocity = Vector2.ZERO
		move_and_slide()
		anim_index = 0
		_set_sprite_frame(0)
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	global_position = global_position.clamp(room_bounds.position, room_bounds.end)
	_set_interaction_hint(_get_nearest_interactable() as LogicSwitch)
	
	if direction.length() > 0.1:
		if absf(direction.x) > absf(direction.y):
			facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
		else:
			facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
		sprite.flip_h = facing_direction.x < 0.0
		attack_zone.position = facing_direction * 24.0
		
	if direction.length() > 0.1:
		anim_timer += delta
		if anim_timer >= 0.14:
			anim_timer = 0.0
			anim_index = (anim_index + 1) % walk_frames.size()
			_set_sprite_frame(anim_index)
	else:
		anim_index = 0
		_set_sprite_frame(0)

func _apply_saved_shop_items(save_manager_override: Node = null) -> void:
	var save_manager := save_manager_override if save_manager_override else get_node_or_null("/root/SaveManager")
	if save_manager == null:
		return

	for item_name in inventory.keys():
		if inventory[item_name].has("shop_id") or inventory[item_name].has("loot_id"):
			inventory.erase(item_name)
	equipped_weapon = ""
	equipped_armor = ""

	for weapon_id in save_manager.owned_shop_weapon_ids:
		var definition: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS.get(weapon_id, {})
		if definition.is_empty():
			continue
		var item_name: String = definition["name"]
		var shop_weapon := {
			"name": item_name,
			"kind": LOOT_TABLE.ItemKind.EQUIPMENT,
			"attack": int(definition["attack"]),
			"heal": 0,
			"attack_motion": LOOT_TABLE.AttackMotion.SLASH,
			"sprite_angle": -52.0,
			"icon": load(String(definition["icon"])),
			"shop_id": weapon_id
		}
		inventory[item_name] = shop_weapon
		if save_manager.equipped_shop_weapon_id == weapon_id:
			equipped_weapon = item_name

	for equipment_id in save_manager.owned_shop_equipment_ids:
		var definition: Dictionary = SHOP_ITEM_DATABASE.EQUIPMENT_ITEMS.get(equipment_id, {})
		if definition.is_empty():
			continue
		var item_name: String = definition["name"]
		inventory[item_name] = {
			"name": item_name,
			"kind": LOOT_TABLE.ItemKind.EQUIPMENT,
			"attack": 0,
			"defense": int(definition["defense"]),
			"heal": 0,
			"attack_motion": LOOT_TABLE.AttackMotion.UNARMED,
			"sprite_angle": 0.0,
			"icon": load(String(definition["icon"])),
			"shop_id": equipment_id
		}
		if save_manager.equipped_shop_equipment_id == equipment_id:
			equipped_armor = item_name

	for loot_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
		var quantity: int = save_manager.get_loot_item_count(String(loot_id))
		if quantity <= 0:
			continue
		var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[loot_id]
		var item_name: String = definition["name"]
		if String(definition["type"]) == "weapon":
			inventory[item_name] = {
				"name": item_name,
				"kind": LOOT_TABLE.ItemKind.EQUIPMENT,
				"attack": int(definition["attack"]),
				"heal": int(definition.get("heal", 0)),
				"attack_motion": int(definition["attack_motion"]),
				"sprite_angle": float(definition["sprite_angle"]),
				"rarity": String(definition.get("rarity", "Loot")),
				"icon": load(String(definition["icon"])),
				"loot_id": String(loot_id)
			}
			if save_manager.equipped_shop_weapon_id == loot_id:
				equipped_weapon = item_name
		else:
			inventory[item_name] = {
				"name": item_name,
				"kind": LOOT_TABLE.ItemKind.CONSUMABLE,
				"heal": int(definition["heal"]),
				"quantity": quantity,
				"icon": load(String(definition["icon"])),
				"loot_id": String(loot_id)
			}

	for potion_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
		var quantity: int = save_manager.get_shop_potion_count(potion_id)
		if quantity <= 0:
			continue
		var definition: Dictionary = SHOP_ITEM_DATABASE.POTION_ITEMS[potion_id]
		var item_name: String = definition["name"]
		inventory[item_name] = {
			"name": item_name,
			"kind": LOOT_TABLE.ItemKind.CONSUMABLE,
			"heal": int(definition["heal"]),
			"quantity": quantity,
			"icon": load(String(definition["icon"])),
			"shop_id": potion_id
		}
	saved_inventory = inventory.duplicate(true)
	saved_equipped_weapon = equipped_weapon
	saved_equipped_armor = equipped_armor

	var skin_definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(save_manager.equipped_shop_skin_id, {})
	active_skin_texture = load(String(skin_definition["icon"])) as Texture2D if not skin_definition.is_empty() else null
	_set_sprite_frame(anim_index)

func _set_sprite_frame(frame_index: int) -> void:
	if not is_inside_tree() or sprite == null:
		return
	if active_skin_texture:
		sprite.texture = active_skin_texture
		var source_height := maxf(1.0, walk_frames[0].get_size().y)
		var skin_height := maxf(1.0, active_skin_texture.get_size().y)
		sprite.scale = default_sprite_scale * (source_height / skin_height)
	else:
		sprite.texture = walk_frames[frame_index % walk_frames.size()]
		sprite.scale = default_sprite_scale

func _get_nearest_interactable() -> Area2D:
	var closest_area: Area2D
	var closest_distance := INF
	for area in interaction_zone.get_overlapping_areas():
		if area.has_method("interact"):
			var distance := global_position.distance_squared_to(area.global_position)
			if distance < closest_distance:
				closest_area = area
				closest_distance = distance
	return closest_area

func _set_interaction_hint(target: LogicSwitch) -> void:
	if target and not target.can_show_interaction_hint():
		target = null
	if target == hinted_switch:
		return
	if is_instance_valid(hinted_switch):
		hinted_switch.set_interaction_hint("")
	hinted_switch = target
	if hinted_switch:
		for binding in InputMap.action_get_events("interact"):
			if binding is InputEventKey:
				var code: Key = binding.physical_keycode if binding.physical_keycode != KEY_NONE else binding.keycode
				hinted_switch.set_interaction_hint(OS.get_keycode_string(code))
				break

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_set_interaction_hint(null)

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or is_knocked_out:
		return

	if event.is_action_pressed("interact"):
		var closest_area := _get_nearest_interactable()
		if closest_area:
			closest_area.interact()
	elif event.is_action_pressed("attack"):
		perform_attack()

func perform_attack() -> void:
	if not controls_enabled or is_knocked_out or is_attacking:
		return
	is_attacking = true
	var weapon: Dictionary = inventory.get(equipped_weapon, {})
	attack_animation = attack_visual.play(weapon, facing_direction, ATTACK_DURATION)
	attack_animation.finished.connect(_finish_attack)
	attack_sfx.play()

	for body in attack_zone.get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(attack_damage)

func _finish_attack() -> void:
	attack_visual.hide()
	attack_animation = null
	is_attacking = false

func take_damage(amount: int) -> void:
	if is_knocked_out or amount <= 0:
		return

	var reduced_damage := maxi(1, roundi(float(amount) * (100.0 - defense_bonus) / 100.0))
	current_hp = max(0, current_hp - reduced_damage)
	saved_hp = current_hp
	emit_stats()
	sprite.modulate = Color(1.0, 0.3, 0.3)
	if current_hp <= 0:
		is_knocked_out = true
		set_controls_enabled(false)
	await get_tree().create_timer(0.15).timeout
	if is_knocked_out:
		var current_scene := get_tree().current_scene
		var current_path := current_scene.scene_file_path if current_scene else ""
		GameOverUI.trigger_game_over(get_tree(), current_path)
	else:
		sprite.modulate = Color(1.0, 1.0, 1.0)

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled and not is_knocked_out
	if not controls_enabled:
		_set_interaction_hint(null)
		velocity = Vector2.ZERO
		if attack_animation:
			attack_animation.kill()
			_finish_attack()

func collect_loot(items: Array[Dictionary]) -> void:
	if is_knocked_out:
		return

	var collected := PackedStringArray()
	var save_manager := get_node_or_null("/root/SaveManager")
	for item in items:
		var item_name: String = item["name"]
		var kind: LOOT_TABLE.ItemKind = item["kind"]
		var loot_id := String(item.get("loot_id", ""))
		if not loot_id.is_empty() and save_manager:
			var was_owned: bool = int(save_manager.get_loot_item_count(loot_id)) > 0
			if not save_manager.add_loot_item(loot_id) and kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
			if was_owned and kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
		if inventory.has(item_name):
			if kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
			inventory[item_name]["quantity"] += 1
		else:
			var entry := item.duplicate()
			entry.erase("weight")
			entry["quantity"] = 1
			inventory[item_name] = entry
			if kind == LOOT_TABLE.ItemKind.EQUIPMENT:
				if equipped_weapon.is_empty():
					equipped_weapon = item_name
					if save_manager and not loot_id.is_empty():
						save_manager.equip_shop_weapon(loot_id)
				current_hp = mini(max_hp, current_hp + int(entry["heal"]))
		collected.append(item_name)

	if collected.is_empty():
		notify("LOOT PENJAGA", "Perlengkapan di dalam loot sudah kamu miliki.")
		return
	saved_inventory = inventory.duplicate(true)
	saved_equipped_weapon = equipped_weapon
	saved_hp = current_hp
	emit_stats()
	notify("LOOT DIDAPAT", ", ".join(collected))

func toggle_weapon(item_name: String) -> bool:
	if is_knocked_out or not inventory.has(item_name):
		return false
	if inventory[item_name]["kind"] != LOOT_TABLE.ItemKind.EQUIPMENT or inventory[item_name].has("defense"):
		return false

	equipped_weapon = "" if equipped_weapon == item_name else item_name
	saved_equipped_weapon = equipped_weapon
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var equipped_item: Dictionary = inventory.get(equipped_weapon, {})
		save_manager.equip_shop_weapon(String(equipped_item.get("shop_id", equipped_item.get("loot_id", ""))))
	emit_stats()
	return true

func toggle_armor(item_name: String) -> bool:
	if is_knocked_out or not inventory.has(item_name):
		return false
	var item: Dictionary = inventory[item_name]
	if item["kind"] != LOOT_TABLE.ItemKind.EQUIPMENT or not item.has("defense"):
		return false
	equipped_armor = "" if equipped_armor == item_name else item_name
	saved_equipped_armor = equipped_armor
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var equipped_item: Dictionary = inventory.get(equipped_armor, {})
		save_manager.equip_shop_equipment(String(equipped_item.get("shop_id", "")))
	emit_stats()
	return true

func has_boss_chip() -> bool:
	return inventory.has(LOOT_TABLE.CHIP_NAME)

func consume_boss_chip() -> void:
	inventory.erase(LOOT_TABLE.CHIP_NAME)
	saved_inventory = inventory.duplicate(true)

func use_consumable(item_name: String) -> int:
	if is_knocked_out or current_hp >= max_hp or not inventory.has(item_name):
		return 0

	var item := inventory[item_name]
	if item["kind"] != LOOT_TABLE.ItemKind.CONSUMABLE:
		return 0

	var healed := mini(max_hp - current_hp, int(item["heal"]))
	current_hp += healed
	item["quantity"] -= 1
	if item.has("shop_id"):
		var save_manager := get_node_or_null("/root/SaveManager")
		if save_manager:
			save_manager.consume_shop_potion(String(item["shop_id"]))
	elif item.has("loot_id"):
		var save_manager := get_node_or_null("/root/SaveManager")
		if save_manager:
			save_manager.consume_loot_item(String(item["loot_id"]))
	if item["quantity"] == 0:
		inventory.erase(item_name)
	saved_inventory = inventory.duplicate(true)
	saved_hp = current_hp
	emit_stats()
	return healed

func notify(title: String, text: String) -> void:
	show_message.emit(title, text)

func emit_stats() -> void:
	stats_changed.emit(current_hp, max_hp, attack_damage, defense_bonus)
