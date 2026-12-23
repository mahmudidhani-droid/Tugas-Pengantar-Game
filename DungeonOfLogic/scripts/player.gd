extends CharacterBody2D
class_name Player

signal stats_changed(hp: int, max_hp: int, atk: int, defense: int)
signal show_message(title: String, text: String)
signal controls_enabled_changed

const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const ATTACK_VISUAL := preload("res://scripts/player_attack_visual.gd")
const EQUIPPED_FRAMES := preload("res://scripts/player_equipped_frames.gd")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const DEFAULT_SKIN_ID := "skin_knight"
const ANGEL_KNIGHT_SKIN_ID := "skin_angel_knight"
const DEFAULT_SKIN_VIEWS: SpriteFrames = preload("res://assets/Player/knight_directions.tres")
const SKIN_DIRECTIONS := {
	Vector2.DOWN: &"down",
	Vector2.LEFT: &"left",
	Vector2.RIGHT: &"right",
	Vector2.UP: &"up"
}
const WALK_STEP_DURATION := 0.28
const DRAGON_WALK_STEP_DURATION := 0.5
const DRAGON_WALK_STEP_LIMIT := 1
const SKIN_TAKEOFF_DURATION := 0.16
const SKIN_FLIGHT_HEIGHT := 6.0
const SKIN_HOVER_PERIOD := 0.6
const SKIN_HOVER_HEIGHT := 1.4
# Ground anchors and body scale in source pixels. Wings and swords extend past the body.
const FLYING_SKIN_POSES := {
	DEFAULT_SKIN_ID: {
		&"down": {"anchor": Vector2(136, 254), "body_height": 254.0},
		&"left": {"anchor": Vector2(257, 613), "body_height": 580.0},
		&"right": {"anchor": Vector2(186, 426), "body_height": 407.0},
		&"up": {"anchor": Vector2(64, 177), "body_height": 168.0},
		&"step_left": {"anchor": Vector2(299, 475), "body_height": 491.0},
		&"step_right": {"anchor": Vector2(75, 84), "body_height": 94.0},
		&"fly": {"anchor": Vector2(82, 130), "body_height": 105.0}
	},
	"skin_paladin": {
		&"down": {"anchor": Vector2(135, 254), "body_height": 253.0},
		&"left": {"anchor": Vector2(270, 616), "body_height": 585.0},
		&"right": {"anchor": Vector2(199, 433), "body_height": 425.0},
		&"up": {"anchor": Vector2(70, 176), "body_height": 170.0},
		&"step_left": {"anchor": Vector2(303, 459), "body_height": 494.0},
		&"step_right": {"anchor": Vector2(69, 84), "body_height": 95.0},
		&"fly": {"anchor": Vector2(78, 128), "body_height": 105.0}
	},
	"skin_mage_knight": {
		&"down": {"anchor": Vector2(130, 254), "body_height": 254.0},
		&"left": {"anchor": Vector2(258, 623), "body_height": 603.0},
		&"right": {"anchor": Vector2(183, 428), "body_height": 418.0},
		&"up": {"anchor": Vector2(70, 160), "body_height": 140.0},
		&"step_left": {"anchor": Vector2(300, 445), "body_height": 465.0},
		&"step_right": {"anchor": Vector2(69, 86), "body_height": 94.0},
		&"fly": {"anchor": Vector2(83, 134), "body_height": 106.0}
	},
	ANGEL_KNIGHT_SKIN_ID: {
		&"down": {"anchor": Vector2(130, 241), "body_height": 199.0},
		&"left": {"anchor": Vector2(229, 580), "body_height": 466.0},
		&"right": {"anchor": Vector2(206, 406), "body_height": 330.0},
		&"up": {"anchor": Vector2(67, 150), "body_height": 103.0},
		&"step_left": {"anchor": Vector2(270, 479), "body_height": 451.0},
		&"step_right": {"anchor": Vector2(72, 87), "body_height": 88.0},
		&"fly": {"anchor": Vector2(82, 127), "body_height": 101.0}
	}
}
# These poses contain both the character and the slash, so align the body rather than the full effect.
const SKIN_ATTACK_LAYOUT := {
	&"attack_right": [
		{"anchor": Vector2(84, 128), "body_height": 112.0},
		{"anchor": Vector2(66, 123), "body_height": 103.0},
		{"anchor": Vector2(116, 147), "body_height": 112.0}
	],
	&"attack_left": [
		{"anchor": Vector2(465, 474), "body_height": 410.0},
		{"anchor": Vector2(400, 482), "body_height": 393.0},
		{"anchor": Vector2(542, 528), "body_height": 395.0}
	]
}
# Ground anchors are relative to the individual frame, including frames from an atlas.
const SKIN_VERTICAL_ATTACK_LAYOUT := {
	DEFAULT_SKIN_ID: {
		&"attack_down": [
			{"anchor": Vector2(128, 187), "body_height": 145.0},
			{"anchor": Vector2(127, 192), "body_height": 151.0},
			{"anchor": Vector2(126, 183), "body_height": 138.0}
		],
		&"attack_up": [
			{"anchor": Vector2(125, 222), "body_height": 127.0},
			{"anchor": Vector2(123, 222), "body_height": 128.0},
			{"anchor": Vector2(125, 222), "body_height": 129.0}
		]
	},
	"skin_paladin": {
		&"attack_down": [
			{"anchor": Vector2(132, 181), "body_height": 146.0},
			{"anchor": Vector2(126, 179), "body_height": 142.0},
			{"anchor": Vector2(127, 178), "body_height": 133.0}
		],
		&"attack_up": [
			{"anchor": Vector2(125, 224), "body_height": 128.0},
			{"anchor": Vector2(114, 223), "body_height": 132.0},
			{"anchor": Vector2(119, 223), "body_height": 126.0}
		]
	},
	"skin_mage_knight": {
		&"attack_down": [
			{"anchor": Vector2(125, 197), "body_height": 141.0},
			{"anchor": Vector2(114, 196), "body_height": 138.0},
			{"anchor": Vector2(125, 195), "body_height": 133.0}
		],
		&"attack_up": [
			{"anchor": Vector2(124, 223), "body_height": 123.0},
			{"anchor": Vector2(113, 222), "body_height": 128.0},
			{"anchor": Vector2(127, 223), "body_height": 126.0}
		]
	},
	ANGEL_KNIGHT_SKIN_ID: {
		&"attack_down": [
			{"anchor": Vector2(135, 255), "body_height": 160.0},
			{"anchor": Vector2(130, 255), "body_height": 160.0},
			{"anchor": Vector2(125, 255), "body_height": 160.0}
		],
		&"attack_up": [
			{"anchor": Vector2(122, 255), "body_height": 160.0},
			{"anchor": Vector2(124, 255), "body_height": 160.0},
			{"anchor": Vector2(122, 255), "body_height": 160.0}
		]
	}
}
const SKIN_ATTACK_COLORS := {
	DEFAULT_SKIN_ID: Color(0.18, 0.55, 1.0),
	"skin_paladin": Color(1.0, 0.64, 0.12),
	"skin_mage_knight": Color(0.62, 0.20, 1.0),
	ANGEL_KNIGHT_SKIN_ID: Color(1.0, 0.74, 0.21)
}
const ATTACK_DURATION := 0.2
const ATTACK_DISTANCE := 24.0
const DEFAULT_MAX_HP := 100
const BASE_ATTACK_DAMAGE := 25
const MAX_DEFENSE_BONUS := 75
const MOVEMENT_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const ANGEL_SKILLS := {
	"angel_divine_crescent": {
		"animation": &"divine_crescent",
		"cooldown": 4.0,
		"duration": 0.55,
		"damage_multiplier": 1.5
	},
	"angel_celestial_wings": {
		"animation": &"celestial_wings",
		"cooldown": 7.0,
		"duration": 0.7,
		"damage_multiplier": 1.25
	},
	"angel_heaven_judgment": {
		"animation": &"heaven_judgment",
		"cooldown": 18.0,
		"duration": 0.9,
		"damage_multiplier": 3.0
	}
}
const ANGEL_EQUIPPED_SKILL_POSES := {
	&"divine_crescent": [&"attack_1", &"attack_2", &"attack_3"],
	&"celestial_wings": [&"attack_3"],
	&"heaven_judgment": [&"attack_2", &"attack_3"]
}

static var saved_hp: int = 100
static var saved_hp_hero_id: String = ""
static var saved_equipped_weapon: String = ""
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
var movement_input_blocked: bool = false
var active_skin_id: String = ""
var active_playable_hero_id: String = ""
var active_hero_animations: SpriteFrames
var hero_animation_name: StringName = &""
var hero_animation_elapsed: float = 0.0
var hero_animation_duration: float = 0.0
var sprite_alignment_offset_y: float = 0.0
var angel_attack_combo_index: int = 0
var is_angel_basic_attacking: bool = false
var skill_cooldowns: Dictionary[String, float] = {}
var active_skill_effects: Array[Sprite2D] = []
var attack_damage: int:
	get:
		var weapon: Dictionary = inventory.get(equipped_weapon, {})
		return calculate_attack_damage(base_attack_damage, int(weapon.get("attack", 0)))
var defense_bonus: int:
	get:
		var hero_defense: Dictionary = PLAYABLE_HERO_DATABASE.get_hero(active_playable_hero_id)
		if not hero_defense.is_empty():
			return calculate_defense_bonus(int(hero_defense["defense"]))
		var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(active_skin_id, {})
		return calculate_defense_bonus(int(skin.get("defense", 0)))
var facing_direction: Vector2 = Vector2.DOWN
var walk_time: float = 0.0
var dragon_move_time: float = 0.0
var dragon_move_steps: int = 0
var skin_move_elapsed: float = 0.0
var skin_flight_faces_left: bool = false
var skin_attack_pose: StringName = &""
var skin_attack_combo_index: int = -1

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
var active_skin_views: SpriteFrames = DEFAULT_SKIN_VIEWS
var sprite_visible_bounds_cache: Dictionary = {}
var frame_content_bounds_cache: Dictionary = {}
var equipped_body_frame: Dictionary = {}
var weapon_anchor_texture: Texture2D
var weapon_anchor_flipped := false
var weapon_attack_direction := Vector2.DOWN

@onready var interaction_zone: Area2D = $InteractionZone
@onready var attack_zone: Area2D = $AttackZone
@onready var attack_shape: CollisionShape2D = $AttackZone/CollisionShape2D
@onready var attack_visual: ATTACK_VISUAL = $AttackVisual
@onready var sprite: Sprite2D = $Sprite2D
@onready var default_sprite_scale: Vector2 = sprite.scale
@onready var default_sprite_height: float = sprite.texture.get_height()
@onready var default_sprite_offset: Vector2 = sprite.offset
@onready var default_sprite_position: Vector2 = sprite.position
@onready var attack_sfx: AudioStreamPlayer = $AttackSFX
@onready var hero_effect_sprite: Sprite2D = $HeroEffect

static func calculate_attack_damage(base_damage: int, weapon_attack: int) -> int:
	return base_damage + weapon_attack

static func calculate_defense_bonus(armor_defense: int) -> int:
	return clampi(armor_defense, 0, MAX_DEFENSE_BONUS)

static func reset_progress() -> void:
	saved_hp = 100
	saved_hp_hero_id = ""
	saved_equipped_weapon = ""
	saved_inventory.clear()
	level_start_progress.clear()

static func restore_level_start_progress(scene_path: String) -> void:
	if not level_start_progress.has(scene_path):
		return
	var snapshot: Dictionary = level_start_progress[scene_path]
	saved_hp = int(snapshot["hp"])
	saved_hp_hero_id = String(snapshot["hp_hero_id"])
	saved_equipped_weapon = snapshot["equipped_weapon"]
	saved_inventory = snapshot["inventory"].duplicate(true)

func _is_angel_hero() -> bool:
	return active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID

func _is_dragon_knight() -> bool:
	return active_playable_hero_id.is_empty() and active_skin_id == PLAYABLE_HERO_DATABASE.DARK_KNIGHT_SKIN_ID

func _visual_skin_id() -> String:
	return DEFAULT_SKIN_ID if active_skin_id.is_empty() else active_skin_id

func _uses_flying_skin() -> bool:
	return active_playable_hero_id.is_empty() and FLYING_SKIN_POSES.has(_visual_skin_id())

func _reset_dragon_walk_bout() -> void:
	dragon_move_time = 0.0
	dragon_move_steps = 0

func _ready() -> void:
	add_to_group("player")
	inventory = saved_inventory.duplicate(true)
	equipped_weapon = saved_equipped_weapon
	_apply_saved_shop_items()
	_update_equipped_weapon_visual()
	if saved_hp_hero_id != active_playable_hero_id:
		saved_hp = max_hp
		saved_hp_hero_id = active_playable_hero_id
	current_hp = clampi(saved_hp, 0, max_hp)
	var current_scene := get_tree().current_scene
	if current_scene and not level_start_progress.has(current_scene.scene_file_path):
		level_start_progress[current_scene.scene_file_path] = {
			"hp": saved_hp,
			"hp_hero_id": saved_hp_hero_id,
			"equipped_weapon": saved_equipped_weapon,
			"inventory": saved_inventory.duplicate(true)
		}
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		save_manager.loadout_changed.connect(_on_loadout_changed)
	emit_stats()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		movement_input_blocked = true
		for action in MOVEMENT_ACTIONS:
			Input.action_release(action)
		velocity = Vector2.ZERO
		walk_time = 0.0
		skin_move_elapsed = 0.0
	elif what == NOTIFICATION_PAUSED:
		skin_move_elapsed = 0.0
		_set_interaction_hint(null)

func _physics_process(delta: float) -> void:
	for skill_id in skill_cooldowns.keys():
		skill_cooldowns[skill_id] = maxf(0.0, float(skill_cooldowns[skill_id]) - delta)
	if not controls_enabled or is_knocked_out:
		velocity = Vector2.ZERO
		move_and_slide()
		walk_time = 0.0
		_update_sprite(delta)
		_update_equipped_weapon_visual()
		return

	if movement_input_blocked:
		for action in MOVEMENT_ACTIONS:
			if Input.is_action_pressed(action):
				velocity = Vector2.ZERO
				move_and_slide()
				walk_time = 0.0
				_update_sprite(delta)
				_update_equipped_weapon_visual()
				return
		movement_input_blocked = false

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var is_running := active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID and Input.is_action_pressed("angel_sprint")
	velocity = direction * speed * (1.45 if is_running else 1.0)
	move_and_slide()
	global_position = global_position.clamp(room_bounds.position, room_bounds.end)
	_set_interaction_hint(_get_nearest_interactable() as LogicSwitch)
	
	if direction.length() > 0.1:
		if absf(direction.x) > absf(direction.y):
			facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
		else:
			facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
		attack_zone.position = facing_direction * ATTACK_DISTANCE
		walk_time = fmod(walk_time + delta, WALK_STEP_DURATION / (1.45 if is_running else 1.0))
		if _is_dragon_knight():
			dragon_move_time += delta
			dragon_move_steps = int(dragon_move_time / DRAGON_WALK_STEP_DURATION)
	else:
		walk_time = 0.0
		if _is_dragon_knight():
			_reset_dragon_walk_bout()
	_update_sprite(delta)
	_update_equipped_weapon_visual()

func _apply_saved_shop_items(save_manager_override: Node = null) -> void:
	var save_manager := save_manager_override if save_manager_override else get_node_or_null("/root/SaveManager")
	if save_manager == null:
		return

	for item_name in inventory.keys():
		if inventory[item_name].has("shop_id") or inventory[item_name].has("loot_id"):
			inventory.erase(item_name)

	for weapon_id in save_manager.owned_shop_weapon_ids:
		_add_saved_weapon(String(weapon_id))

	for loot_id in SHOP_ITEM_DATABASE.LOOT_ITEMS:
		var quantity: int = save_manager.get_loot_item_count(String(loot_id))
		if quantity <= 0:
			continue
		var definition: Dictionary = SHOP_ITEM_DATABASE.LOOT_ITEMS[loot_id]
		var item_name: String = definition["name"]
		if String(definition["type"]) == "weapon":
			_add_saved_weapon(String(loot_id))
		else:
			_add_potion_inventory_item(item_name, definition, quantity, "loot", String(loot_id))

	for potion_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
		var quantity: int = save_manager.get_shop_potion_count(potion_id)
		if quantity <= 0:
			continue
		var definition: Dictionary = SHOP_ITEM_DATABASE.POTION_ITEMS[potion_id]
		var item_name: String = definition["name"]
		_add_potion_inventory_item(item_name, definition, quantity, "shop", String(potion_id))
	equipped_weapon = _add_saved_weapon(save_manager.get_active_weapon_id())
	saved_inventory = inventory.duplicate(true)
	saved_equipped_weapon = equipped_weapon
	_apply_saved_appearance(save_manager)

func _add_saved_weapon(weapon_id: String) -> String:
	var definition := SHOP_ITEM_DATABASE.get_weapon(weapon_id)
	if definition.is_empty():
		return ""
	var item_name := String(definition["name"])
	var source_key := "loot_id" if SHOP_ITEM_DATABASE.LOOT_ITEMS.has(weapon_id) else "shop_id"
	if String(inventory.get(item_name, {}).get(source_key, "")) != weapon_id:
		inventory[item_name] = {
			"name": item_name,
			"kind": LOOT_TABLE.ItemKind.EQUIPMENT,
			"attack": int(definition["attack"]),
			"heal": int(definition.get("heal", 0)),
			"attack_motion": int(definition.get("attack_motion", LOOT_TABLE.AttackMotion.SLASH)),
			"sprite_angle": float(definition.get("sprite_angle", -52.0)),
			"rarity": String(definition["rarity"]),
			"icon": load(String(definition["icon"])),
			source_key: weapon_id
		}
	return item_name

func _on_loadout_changed() -> void:
	var save_manager := get_node("/root/SaveManager")
	var previous_weapon := equipped_weapon
	equipped_weapon = _add_saved_weapon(save_manager.get_active_weapon_id())
	saved_equipped_weapon = equipped_weapon
	saved_inventory = inventory.duplicate(true)
	var appearance_changed: bool = active_playable_hero_id != save_manager.selected_playable_hero_id or active_skin_id != save_manager.equipped_shop_skin_id
	if attack_animation and (appearance_changed or previous_weapon != equipped_weapon):
		attack_animation.kill()
		_finish_attack()
	if appearance_changed:
		_apply_saved_appearance(save_manager)
		current_hp = mini(current_hp, max_hp)
		saved_hp = current_hp
		saved_hp_hero_id = active_playable_hero_id
	elif previous_weapon != equipped_weapon:
		_update_sprite()
	_update_equipped_weapon_visual()
	emit_stats()

func _apply_saved_appearance(save_manager: Node) -> void:
	active_playable_hero_id = String(save_manager.selected_playable_hero_id)
	var hero_definition := PLAYABLE_HERO_DATABASE.get_hero(active_playable_hero_id)
	if hero_definition.is_empty():
		active_playable_hero_id = ""
	max_hp = int(hero_definition.get("max_hp", DEFAULT_MAX_HP))
	base_attack_damage = int(hero_definition.get("attack_damage", BASE_ATTACK_DAMAGE))
	active_hero_animations = PLAYABLE_HERO_DATABASE.get_hero_animation_frames(active_playable_hero_id)
	var skin_definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(save_manager.equipped_shop_skin_id, {})
	active_skin_id = String(save_manager.equipped_shop_skin_id)
	active_skin_texture = load(String(skin_definition["icon"])) as Texture2D if not skin_definition.is_empty() else null
	active_skin_views = DEFAULT_SKIN_VIEWS
	if skin_definition.has("views"):
		var skin_views := load(String(skin_definition["views"])) as SpriteFrames
		if skin_views:
			active_skin_views = skin_views
	if active_hero_animations == null and active_skin_id == PLAYABLE_HERO_DATABASE.DARK_KNIGHT_SKIN_ID:
		active_hero_animations = PLAYABLE_HERO_DATABASE.get_dark_knight_animation_frames()
	if not _uses_flying_skin():
		var front_texture: Texture2D
		if active_hero_animations:
			front_texture = active_hero_animations.get_frame_texture(&"idle", 0)
		else:
			front_texture = active_skin_views.get_frame_texture(&"down", 0)
		if front_texture:
			sprite.scale = default_sprite_scale * (default_sprite_height / maxf(1.0, front_texture.get_height()))
		sprite.offset = default_sprite_offset
	skin_move_elapsed = 0.0
	skin_flight_faces_left = facing_direction == Vector2.LEFT
	skin_attack_pose = &""
	skin_attack_combo_index = -1
	angel_attack_combo_index = 0
	_reset_dragon_walk_bout()
	_update_sprite()

func _canonical_potion_name(item_name: String, heal: int) -> String:
	var shop_definition := SHOP_ITEM_DATABASE.get_potion_definition_for_heal(heal)
	return String(shop_definition.get("name", item_name))

func _add_potion_inventory_item(item_name: String, definition: Dictionary, quantity: int, source: String, item_id: String) -> void:
	var heal := int(definition["heal"])
	var shop_definition := SHOP_ITEM_DATABASE.get_potion_definition_for_heal(heal)
	var canonical_name := String(shop_definition.get("name", item_name))
	var icon_path := String(shop_definition.get("icon", definition["icon"]))
	if inventory.has(canonical_name):
		var existing: Dictionary = inventory[canonical_name]
		existing["quantity"] = int(existing["quantity"]) + quantity
		existing["icon"] = load(icon_path)
		_add_consumable_source(existing, source, item_id, quantity)
		inventory[canonical_name] = existing
		return

	var entry := {
		"name": canonical_name,
		"kind": LOOT_TABLE.ItemKind.CONSUMABLE,
		"heal": heal,
		"quantity": quantity,
		"icon": load(icon_path)
	}
	_add_consumable_source(entry, source, item_id, quantity)
	inventory[canonical_name] = entry

func _add_consumable_source(item: Dictionary, source: String, item_id: String, quantity: int) -> void:
	var source_counts: Dictionary = item.get("source_counts", {})
	var source_key := source + ":" + item_id if not item_id.is_empty() else "untracked"
	source_counts[source_key] = int(source_counts.get(source_key, 0)) + quantity
	item["source_counts"] = source_counts
	if source == "shop":
		item["shop_id"] = item_id
	elif source == "loot":
		item["loot_id"] = item_id

func _set_sprite_frame(frame_index: int) -> void:
	if not is_inside_tree() or sprite == null:
		return
	if active_hero_animations:
		var hero_animation := hero_animation_name if active_hero_animations.has_animation(hero_animation_name) else &"idle"
		_set_angel_animation_frame(hero_animation, frame_index)
		return
	if active_skin_views:
		var direction: StringName = SKIN_DIRECTIONS[facing_direction]
		if active_skin_views.has_animation(direction) and active_skin_views.get_frame_count(direction) > 0:
			var frame_count := active_skin_views.get_frame_count(direction)
			sprite.texture = _body_texture(active_skin_views.get_frame_texture(direction, frame_index % frame_count))
			sprite.flip_h = false
			return
	if active_skin_texture:
		sprite.texture = _body_texture(active_skin_texture)
		var source_height := maxf(1.0, walk_frames[0].get_size().y)
		var skin_height := maxf(1.0, active_skin_texture.get_size().y)
		sprite.scale = default_sprite_scale * (source_height / skin_height)
	else:
		sprite.texture = _body_texture(walk_frames[frame_index % walk_frames.size()])
		sprite.scale = default_sprite_scale

func _body_texture(original: Texture2D) -> Texture2D:
	var weapon: Dictionary = inventory.get(equipped_weapon, {})
	equipped_body_frame = {} if weapon.get("icon") == null else EQUIPPED_FRAMES.get_frame(original)
	return equipped_body_frame.get("texture", original)

func _set_angel_animation_frame(animation_name: StringName, frame_index: int) -> void:
	if not active_hero_animations.has_animation(animation_name):
		return
	var frame_count := active_hero_animations.get_frame_count(animation_name)
	if frame_count <= 0:
		return
	var texture := active_hero_animations.get_frame_texture(animation_name, frame_index % frame_count)
	var body_pose := animation_name
	if _is_angel_hero() and not equipped_weapon.is_empty():
		var equipped_poses: Array = ANGEL_EQUIPPED_SKILL_POSES.get(animation_name, [])
		if not equipped_poses.is_empty():
			# The full skill sheets include the native blade and trail in these frames.
			var pose_index := mini(floori(float(frame_index) * equipped_poses.size() / frame_count), equipped_poses.size() - 1)
			body_pose = equipped_poses[pose_index]
			texture = active_hero_animations.get_frame_texture(body_pose, 0)
	if texture == null:
		return
	var body := _body_texture(texture)
	var texture_changed := sprite.texture != body
	sprite.texture = body
	if _is_dragon_knight():
		_set_dragon_knight_locomotion_size(texture)
	else:
		sprite_alignment_offset_y = 0.0
		sprite.scale = default_sprite_scale * (default_sprite_height / maxf(1.0, texture.get_height()))
	var is_combo_attack := body_pose in [&"attack_1", &"attack_2", &"attack_3"]
	var facing_sign := -1.0 if facing_direction.x < 0.0 else 1.0
	if _is_angel_hero():
		sprite.offset = default_sprite_offset + Vector2(30.0 * facing_sign, 0.0) if is_combo_attack else default_sprite_offset
	else:
		sprite.offset = default_sprite_offset
	if _is_dragon_knight():
		sprite.flip_h = facing_direction.x < 0.0 and animation_name in [&"fly", &"fly_up", &"fly_down"]
	else:
		sprite.flip_h = facing_direction.x < 0.0 and body_pose in [&"walk", &"run", &"walk_up", &"walk_down", &"fly", &"fly_up", &"fly_down", &"idle_side", &"holy_slash", &"divine_crescent", &"attack_1", &"attack_2", &"attack_3"]
	if texture_changed:
		sprite.position.y = default_sprite_position.y + sprite_alignment_offset_y - roundf(sin(PI * walk_time / WALK_STEP_DURATION))
		sprite.reset_physics_interpolation()

func _set_dragon_knight_locomotion_size(texture: Texture2D) -> void:
	var reference_texture := active_hero_animations.get_frame_texture(&"idle", 0)
	if reference_texture == null:
		return
	var frame_bounds := _get_sprite_visible_bounds(texture)
	var reference_bounds := _get_sprite_visible_bounds(reference_texture)
	if frame_bounds.size.y <= 0 or reference_bounds.size.y <= 0:
		return

	var reference_scale_y := default_sprite_scale.y * default_sprite_height / reference_texture.get_height()
	var target_visible_height := reference_bounds.size.y * reference_scale_y
	var frame_scale_y := target_visible_height / frame_bounds.size.y
	sprite.scale = Vector2(default_sprite_scale.x / default_sprite_scale.y * frame_scale_y, frame_scale_y)

	var reference_bottom := (float(reference_bounds.end.y) - reference_texture.get_height() * 0.5) * reference_scale_y
	var frame_bottom := (float(frame_bounds.end.y) - texture.get_height() * 0.5) * frame_scale_y
	sprite_alignment_offset_y = reference_bottom - frame_bottom

func _get_sprite_visible_bounds(texture: Texture2D) -> Rect2i:
	var texture_id := texture.get_instance_id()
	if sprite_visible_bounds_cache.has(texture_id):
		return sprite_visible_bounds_cache[texture_id]

	var image := texture.get_image()
	if image.is_compressed():
		var error := image.decompress()
		if error != OK:
			push_error("Tidak dapat membaca batas sprite Dark Knight: " + texture.resource_path)
			return Rect2i(Vector2i.ZERO, texture.get_size())

	var bounds := image.get_used_rect()
	if bounds.size == Vector2i.ZERO:
		push_error("Sprite Dark Knight tidak memiliki piksel terlihat: " + texture.resource_path)
		return Rect2i(Vector2i.ZERO, texture.get_size())
	sprite_visible_bounds_cache[texture_id] = bounds
	return bounds

func _update_flying_skin_sprite(delta: float) -> void:
	var moving := velocity.length_squared() > 0.01
	if not moving and skin_move_elapsed >= WALK_STEP_DURATION and controls_enabled and not movement_input_blocked:
		# A wall can stop movement while the player is still holding a direction in flight.
		moving = Input.get_vector("move_left", "move_right", "move_up", "move_down").length_squared() > 0.01
	var pose: StringName = SKIN_DIRECTIONS[facing_direction]
	var lift := 0.0
	if moving:
		skin_move_elapsed += delta
		if facing_direction.x != 0.0:
			skin_flight_faces_left = facing_direction.x < 0.0
		if skin_move_elapsed >= WALK_STEP_DURATION:
			pose = &"fly"
			var flight_time := skin_move_elapsed - WALK_STEP_DURATION
			var takeoff := smoothstep(0.0, SKIN_TAKEOFF_DURATION, flight_time)
			var hover := sin(TAU * flight_time / SKIN_HOVER_PERIOD) * SKIN_HOVER_HEIGHT
			lift = takeoff * (SKIN_FLIGHT_HEIGHT + hover)
		else:
			match facing_direction:
				Vector2.LEFT:
					pose = &"step_left"
				Vector2.RIGHT:
					pose = &"step_right"
			lift = sin(PI * skin_move_elapsed / WALK_STEP_DURATION)
	else:
		skin_move_elapsed = 0.0

	var frame := 0
	var playing_attack := skin_attack_pose != &""
	if playing_attack:
		pose = skin_attack_pose
		frame = skin_attack_combo_index
	var texture := _body_texture(active_skin_views.get_frame_texture(pose, frame))
	var mirrored := pose == &"fly" and skin_flight_faces_left
	if sprite.texture != texture or sprite.flip_h != mirrored:
		var layout: Dictionary
		if not playing_attack:
			layout = FLYING_SKIN_POSES[_visual_skin_id()][pose]
		elif SKIN_ATTACK_LAYOUT.has(pose):
			layout = SKIN_ATTACK_LAYOUT[pose][frame]
		else:
			layout = SKIN_VERTICAL_ATTACK_LAYOUT[_visual_skin_id()][pose][frame]
		var anchor: Vector2 = layout["anchor"]
		var body_height: float = layout["body_height"]
		if mirrored:
			anchor.x = texture.get_width() - anchor.x
		sprite.texture = texture
		sprite.flip_h = mirrored
		sprite.scale = default_sprite_scale * (default_sprite_height / body_height)
		sprite.offset = default_sprite_offset + texture.get_size() * 0.5 - anchor + Vector2(0.0, body_height * 0.5)
		sprite.position = default_sprite_position - Vector2(0.0, lift)
		sprite.reset_physics_interpolation()
	else:
		sprite.position.y = default_sprite_position.y - lift

func _update_sprite(delta: float = 0.0) -> void:
	if _uses_flying_skin():
		_update_flying_skin_sprite(delta)
		return
	if active_hero_animations:
		var animation_name: StringName
		if hero_animation_duration > 0.0 and hero_animation_elapsed < hero_animation_duration:
			hero_animation_elapsed += delta
			animation_name = hero_animation_name
		else:
			if hero_animation_duration > 0.0:
				hero_animation_duration = 0.0
				hero_animation_name = &""
			var previous_animation := hero_animation_name
			var moving := velocity.length_squared() > 0.01
			var is_running := moving and Input.is_action_pressed("angel_sprint")
			var moving_horizontally := absf(facing_direction.x) > absf(facing_direction.y)
			if moving:
				if moving_horizontally:
					animation_name = &"run" if is_running else &"walk"
				elif facing_direction.y < 0.0:
					animation_name = &"walk_up"
				else:
					animation_name = &"walk_down"
			else:
				match facing_direction:
					Vector2.UP:
						animation_name = &"idle_up"
					Vector2.LEFT, Vector2.RIGHT:
						animation_name = &"idle_side"
					_:
						animation_name = &"idle"
			if _is_dragon_knight():
				if moving and dragon_move_steps >= DRAGON_WALK_STEP_LIMIT:
					animation_name = &"fly"
				elif moving:
					if moving_horizontally:
						animation_name = &"walk_left" if facing_direction.x < 0.0 else &"walk"
					elif facing_direction.y < 0.0:
						animation_name = &"walk_up"
					else:
						animation_name = &"walk_down"
				else:
					match facing_direction:
						Vector2.UP:
							animation_name = &"idle_up"
						Vector2.LEFT:
							animation_name = &"idle_left"
						Vector2.RIGHT:
							animation_name = &"idle_side"
						_:
							animation_name = &"idle"
			if previous_animation != animation_name:
				hero_animation_elapsed = 0.0
			else:
				hero_animation_elapsed += delta
			hero_animation_name = animation_name
		var frame_count := active_hero_animations.get_frame_count(animation_name)
		if frame_count > 0:
			var speed_multiplier := active_hero_animations.get_animation_speed(animation_name)
			var frame_index := int(floor(hero_animation_elapsed * speed_multiplier))
			if active_hero_animations.get_animation_loop(animation_name):
				frame_index %= frame_count
			else:
				frame_index = mini(frame_index, frame_count - 1)
			_set_angel_animation_frame(animation_name, frame_index)
		sprite.position.y = default_sprite_position.y + sprite_alignment_offset_y - roundf(sin(PI * walk_time / WALK_STEP_DURATION))
		return
	_set_sprite_frame(0)
	sprite.position.y = default_sprite_position.y - roundf(sin(PI * walk_time / WALK_STEP_DURATION))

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
		if DisplayServer.is_touchscreen_available():
			hinted_switch.set_interaction_hint("E")
			return
		for binding in InputMap.action_get_events("interact"):
			if binding is InputEventKey:
				var code: Key = binding.physical_keycode if binding.physical_keycode != KEY_NONE else binding.keycode
				hinted_switch.set_interaction_hint(OS.get_keycode_string(code))
				break

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or is_knocked_out:
		return

	if event.is_action_pressed("interact"):
		var closest_area := _get_nearest_interactable()
		if closest_area:
			closest_area.interact()
	elif event.is_action_pressed("attack"):
		# Touch also emulates mouse input for menu buttons.
		if event is InputEventMouseButton and DisplayServer.is_touchscreen_available():
			if event.device == InputEvent.DEVICE_ID_EMULATION or Input.is_emulating_touch_from_mouse():
				return
		perform_attack()
	elif active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID and event.is_action_pressed("angel_divine_crescent"):
		_use_angel_skill("angel_divine_crescent")
		get_viewport().set_input_as_handled()
	elif active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID and event.is_action_pressed("angel_celestial_wings"):
		_use_angel_skill("angel_celestial_wings")
		get_viewport().set_input_as_handled()
	elif active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID and event.is_action_pressed("angel_heaven_judgment"):
		_use_angel_skill("angel_heaven_judgment")
		get_viewport().set_input_as_handled()

func perform_attack() -> void:
	if not controls_enabled or is_knocked_out:
		return
	var has_hero_attack := active_hero_animations != null
	if is_attacking and (not has_hero_attack or not is_angel_basic_attacking):
		return
	var use_skin_attack := _uses_flying_skin()
	var pose := StringName("attack_%s" % SKIN_DIRECTIONS[facing_direction]) if use_skin_attack else &""
	var weapon: Dictionary = inventory.get(equipped_weapon, {})
	var duration := 0.5 if has_hero_attack else ATTACK_DURATION
	var tint: Color = SKIN_ATTACK_COLORS.get(_visual_skin_id(), Color.WHITE) if use_skin_attack else Color.WHITE
	weapon_attack_direction = facing_direction
	is_attacking = true
	if has_hero_attack:
		if is_angel_basic_attacking and attack_animation:
			attack_animation.kill()
		is_angel_basic_attacking = true
		if weapon.is_empty() or not _is_dragon_knight():
			var prefix := "attack_left" if _is_dragon_knight() and facing_direction.x < 0.0 else "attack"
			var attack_pose := StringName("%s_%d" % [prefix, angel_attack_combo_index + 1])
			angel_attack_combo_index = (angel_attack_combo_index + 1) % 3
			_start_angel_action(attack_pose, duration)
		else:
			hero_animation_duration = 0.0
			_update_sprite()
		if not weapon.is_empty():
			hero_effect_sprite.hide()
	elif weapon.is_empty() and use_skin_attack and active_skin_views.has_animation(pose):
		_set_skin_attack_pose(pose)
	else:
		# Frame serangan skin sudah memuat tebasan. Pakai pose bersih untuk efek senjata.
		_update_sprite()
	_sync_weapon_attachment()
	attack_animation = attack_visual.play(weapon, facing_direction, duration, tint)
	attack_animation.finished.connect(_finish_attack)
	attack_sfx.play()

	attack_zone.position = weapon_attack_direction * ATTACK_DISTANCE
	_damage_with_shape(attack_shape.shape, attack_shape.global_transform, attack_damage)

func _set_skin_attack_pose(pose: StringName) -> void:
	skin_attack_pose = pose
	var frame_count := active_skin_views.get_frame_count(skin_attack_pose)
	skin_attack_combo_index = (skin_attack_combo_index + 1) % frame_count
	_update_flying_skin_sprite(0.0)

func _finish_attack() -> void:
	if hero_effect_sprite:
		hero_effect_sprite.visible = false
	for skill_effect in active_skill_effects:
		if is_instance_valid(skill_effect):
			skill_effect.hide()
			skill_effect.queue_free()
	active_skill_effects.clear()
	attack_animation = null
	is_attacking = false
	is_angel_basic_attacking = false
	hero_animation_name = &""
	hero_animation_elapsed = 0.0
	hero_animation_duration = 0.0
	if skin_attack_pose != &"":
		skin_attack_pose = &""
	_update_sprite()
	_update_equipped_weapon_visual()

func get_weapon_pose() -> Dictionary:
	if not equipped_body_frame.is_empty():
		var texture_size := sprite.texture.get_size()
		var grip: Vector2 = equipped_body_frame["hand"]
		var frame_angle: float = equipped_body_frame["angle"]
		var frame_faces_left := sprite.flip_h != _weapon_art_faces_left()
		if sprite.flip_h:
			grip.x = texture_size.x - grip.x
			frame_angle = 180.0 - frame_angle
		if is_attacking:
			# Turning updates the hand, while the current swing keeps its original hit direction.
			frame_angle = rad_to_deg(weapon_attack_direction.angle())
			frame_faces_left = weapon_attack_direction.x < 0.0
		return {
			"hand": sprite.position + (grip - texture_size * 0.5 + sprite.offset) * sprite.scale,
			"angle": frame_angle,
			"length": default_sprite_height * default_sprite_scale.y * 0.38,
			"behind": equipped_body_frame["behind"],
			"faces_left": frame_faces_left
		}
	# Titik pegangan + arah/panjang bilah senjata, dihitung dari kotak sprite yang terlihat pada frame ini.
	var pose_class := _weapon_pose_class()
	var layout: Dictionary = ATTACK_VISUAL.WEAPON_LAYOUT.get(pose_class, ATTACK_VISUAL.WEAPON_LAYOUT[&"side"])
	var box := _get_sprite_visible_box()
	var hand_fraction: Vector2 = layout["hand"]
	var angle: float = float(layout["angle"])
	var art_faces_left := _weapon_art_faces_left()
	var flipped := sprite != null and sprite.flip_h
	var faces_left := flipped != art_faces_left
	if faces_left:
		hand_fraction.x = 1.0 - hand_fraction.x
		angle = 180.0 - angle
	return {
		"hand": box.position + hand_fraction * box.size,
		"angle": angle,
		"length": maxf(float(layout["length"]) * box.size.y, 6.0),
		"behind": bool(layout["behind"]),
		"faces_left": faces_left
	}

func _weapon_pose_class() -> StringName:
	# Kelas pose menentukan titik pegangan: samping, depan, belakang, terbang, atau pose serang.
	if active_hero_animations != null:
		var hero_pose: StringName = hero_animation_name if hero_animation_name != &"" else &"idle"
		match hero_pose:
			&"idle", &"walk_down":
				return &"front"
			&"idle_up", &"walk_up":
				return &"back"
			&"fly", &"fly_up", &"fly_down", &"celestial_wings", &"heaven_judgment":
				return &"fly"
			&"attack_1", &"attack_2", &"attack_3", &"attack_left_1", &"attack_left_2", &"attack_left_3":
				if absf(facing_direction.x) >= absf(facing_direction.y):
					return &"attack_side"
				return &"attack_back" if facing_direction.y < 0.0 else &"attack_front"
			_:
				return &"side"
	var skin_pose: StringName = skin_attack_pose
	if skin_pose == &"" and active_skin_views != null:
		skin_pose = SKIN_DIRECTIONS[facing_direction]
	match skin_pose:
		&"down":
			return &"front"
		&"attack_down":
			return &"attack_front"
		&"up":
			return &"back"
		&"attack_up":
			return &"attack_back"
		&"fly":
			return &"fly"
		&"attack_left", &"attack_right":
			return &"attack_side"
		&"left", &"right", &"step_left", &"step_right":
			return &"side"
	if absf(facing_direction.x) >= absf(facing_direction.y):
		return &"side"
	return &"back" if facing_direction.y < 0.0 else &"front"

func _weapon_art_faces_left() -> bool:
	if not equipped_body_frame.is_empty():
		return equipped_body_frame["faces_left"]
	# Art skin tertentu digambar menghadap kiri; art hero selalu menghadap kanan lalu di-mirror lewat flip_h.
	if active_hero_animations != null:
		return _is_dragon_knight() and hero_animation_name in [&"idle_left", &"walk_left", &"attack_left_1", &"attack_left_2", &"attack_left_3"]
	if skin_attack_pose == &"attack_left":
		return true
	if skin_attack_pose == &"" and active_skin_views != null:
		return SKIN_DIRECTIONS[facing_direction] == &"left"
	return false

func _get_sprite_visible_box() -> Rect2:
	# Kotak isi sprite pada frame saat ini di ruang lokal pemain (ikut flip_h, offset, dan skala).
	if sprite == null or sprite.texture == null:
		return Rect2(Vector2(-12.0, -17.0), Vector2(24.0, 34.0))
	var texture_size := sprite.texture.get_size()
	var bounds := _get_frame_content_bounds(sprite.texture)
	var box_scale := sprite.scale.abs()
	var left_px := float(bounds.position.x)
	if sprite.flip_h:
		left_px = texture_size.x - float(bounds.position.x + bounds.size.x)
	var box_position := Vector2(
		sprite.position.x + (left_px - texture_size.x * 0.5 + sprite.offset.x) * sprite.scale.x,
		sprite.position.y + (float(bounds.position.y) - texture_size.y * 0.5 + sprite.offset.y) * sprite.scale.y
	)
	return Rect2(box_position, Vector2(float(bounds.size.x), float(bounds.size.y)) * box_scale)

func _get_frame_content_bounds(texture: Texture2D) -> Rect2i:
	if texture == null:
		return Rect2i(Vector2i.ZERO, Vector2i(24, 34))
	var texture_id := texture.get_instance_id()
	if frame_content_bounds_cache.has(texture_id):
		return frame_content_bounds_cache[texture_id]
	var bounds := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	var image := _get_frame_image(texture)
	if image != null:
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			bounds = used
	frame_content_bounds_cache[texture_id] = bounds
	return bounds

func _get_frame_image(texture: Texture2D) -> Image:
	var image := texture.get_image()
	if image == null:
		return null
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		var region := atlas.region
		var region_rect := Rect2i(int(region.position.x), int(region.position.y), int(region.size.x), int(region.size.y))
		var atlas_image: Image = null
		if atlas.atlas != null:
			atlas_image = atlas.atlas.get_image()
		if atlas_image != null and region_rect.size.x > 0 and region_rect.size.y > 0 and region_rect.end.x <= atlas_image.get_width() and region_rect.end.y <= atlas_image.get_height():
			image = atlas_image.get_region(region_rect)
	if image.is_compressed():
		image.decompress()
	return image

func _update_equipped_weapon_visual() -> void:
	if is_attacking:
		_sync_weapon_attachment()
		return
	var weapon: Dictionary = inventory.get(equipped_weapon, {})
	if weapon.has("icon"):
		_sync_weapon_attachment()
	attack_visual.show_equipped_weapon(weapon)

func _sync_weapon_attachment() -> void:
	attack_visual.set_weapon_pose(get_weapon_pose())
	if weapon_anchor_texture != sprite.texture or weapon_anchor_flipped != sprite.flip_h:
		weapon_anchor_texture = sprite.texture
		weapon_anchor_flipped = sprite.flip_h
		# The character texture and its reflected grip change immediately on pose switches.
		attack_visual.reset_physics_interpolation()

func _start_angel_action(animation_name: StringName, duration: float) -> void:
	hero_animation_name = animation_name
	hero_animation_elapsed = 0.0
	hero_animation_duration = duration
	if active_hero_animations and active_hero_animations.has_animation(animation_name):
		_set_angel_animation_frame(animation_name, 0)
	_show_hero_attack_effect(animation_name)

func _show_hero_attack_effect(animation_name: StringName) -> void:
	if hero_effect_sprite == null:
		return
	var effect_index := -1
	match animation_name:
		&"attack_1":
			effect_index = 0
		&"attack_2":
			effect_index = 1
		&"attack_3":
			effect_index = 2
	var texture: Texture2D = null
	if effect_index >= 0 and active_hero_animations and active_hero_animations.has_animation(&"attack_effects"):
		texture = active_hero_animations.get_frame_texture(&"attack_effects", effect_index)
	if texture:
		hero_effect_sprite.texture = texture
		hero_effect_sprite.scale = sprite.scale
		hero_effect_sprite.visible = true
	else:
		hero_effect_sprite.visible = false

func _use_angel_skill(skill_id: String) -> void:
	if not _is_angel_hero() or not controls_enabled or is_knocked_out or is_attacking:
		return
	var skill: Dictionary = ANGEL_SKILLS.get(skill_id, {})
	if skill.is_empty():
		return
	var remaining := float(skill_cooldowns.get(skill_id, 0.0))
	if remaining > 0.0:
		notify("SKILL SEDANG COOLDOWN", "Tunggu %.0f detik sebelum menggunakan skill lagi." % ceilf(remaining))
		return

	var duration := float(skill["duration"])
	var damage := roundi(float(attack_damage) * float(skill["damage_multiplier"]))
	weapon_attack_direction = facing_direction
	is_attacking = true
	_start_angel_action(StringName(skill["animation"]), duration)
	_sync_weapon_attachment()
	skill_cooldowns[skill_id] = float(skill["cooldown"])
	attack_animation = create_tween()
	attack_animation.tween_interval(duration)
	attack_animation.tween_callback(_finish_attack)
	attack_sfx.play()

	match skill_id:
		"angel_divine_crescent":
			_show_angel_effect(7, global_position + facing_direction * 56.0, 0.55, duration, facing_direction.angle())
			_damage_angel_rectangle(82.0, 44.0, damage)
		"angel_celestial_wings":
			_show_angel_effect(2, global_position, 0.75, duration, 0.0, -1)
			_damage_angel_radius(60.0, damage)
		"angel_heaven_judgment":
			_show_angel_effect(2, global_position, 1.2, duration, 0.0, -1)
			_show_angel_effect(1, global_position, 0.9, duration, 0.0)
			_damage_angel_radius(116.0, damage)

func _damage_angel_rectangle(reach: float, width: float, damage: int) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(reach, width)
	var center := global_position + facing_direction * (reach * 0.55)
	_damage_with_shape(shape, Transform2D(facing_direction.angle(), center), damage)

func _damage_angel_radius(radius: float, damage: int) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	_damage_with_shape(shape, Transform2D(0.0, global_position), damage)

func _damage_with_shape(shape: Shape2D, hit_transform: Transform2D, damage: int) -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = hit_transform
	query.collision_mask = attack_zone.collision_mask
	query.exclude = [get_rid()]
	var damaged_targets: Array[Node] = []
	for result in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var target := result.get("collider") as Node
		if target and target.has_method("take_damage") and not damaged_targets.has(target):
			damaged_targets.append(target)
			target.call("take_damage", damage)

func _show_angel_effect(frame_index: int, effect_position: Vector2, target_scale: float, duration: float, effect_angle: float, effect_z_index: int = 1) -> void:
	if not active_hero_animations:
		return
	var effect_texture := active_hero_animations.get_frame_texture(&"holy_effects", frame_index)
	if effect_texture == null:
		return
	var effect_sprite := Sprite2D.new()
	effect_sprite.texture = effect_texture
	effect_sprite.centered = true
	effect_sprite.rotation = effect_angle
	effect_sprite.scale = Vector2.ONE * target_scale * 0.55
	effect_sprite.modulate.a = 0.85
	effect_sprite.z_index = effect_z_index
	var scene := get_tree().current_scene
	if scene == null:
		return
	scene.add_child(effect_sprite)
	active_skill_effects.append(effect_sprite)
	effect_sprite.global_position = effect_position
	var tween := effect_sprite.create_tween().set_parallel(true)
	tween.tween_property(effect_sprite, "scale", Vector2.ONE * target_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(effect_sprite, "modulate:a", 0.0, duration)
	tween.finished.connect(effect_sprite.queue_free)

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
	var was_enabled := controls_enabled
	controls_enabled = enabled and not is_knocked_out
	if not controls_enabled:
		_set_interaction_hint(null)
		velocity = Vector2.ZERO
		skin_move_elapsed = 0.0
		if attack_animation:
			attack_animation.kill()
			_finish_attack()
	if controls_enabled != was_enabled:
		controls_enabled_changed.emit()

func collect_loot(items: Array[Dictionary]) -> void:
	if is_knocked_out:
		return

	var collected := PackedStringArray()
	var save_manager := get_node_or_null("/root/SaveManager")
	for item in items:
		var item_name: String = item["name"]
		var kind: LOOT_TABLE.ItemKind = item["kind"]
		var loot_id := String(item.get("loot_id", ""))
		if kind == LOOT_TABLE.ItemKind.CONSUMABLE:
			item_name = _canonical_potion_name(item_name, int(item.get("heal", 0)))
		if not loot_id.is_empty() and save_manager:
			var was_owned: bool = int(save_manager.get_loot_item_count(loot_id)) > 0
			if not save_manager.add_loot_item(loot_id) and kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
			if was_owned and kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
		if inventory.has(item_name):
			if kind != LOOT_TABLE.ItemKind.CONSUMABLE:
				continue
			var existing: Dictionary = inventory[item_name]
			existing["quantity"] = int(existing["quantity"]) + 1
			_add_consumable_source(existing, "loot", loot_id, 1)
			inventory[item_name] = existing
		else:
			var entry := item.duplicate()
			entry.erase("weight")
			entry["name"] = item_name
			entry["quantity"] = 1
			if kind == LOOT_TABLE.ItemKind.CONSUMABLE:
				_add_consumable_source(entry, "loot", loot_id, 1)
			inventory[item_name] = entry
			if kind == LOOT_TABLE.ItemKind.EQUIPMENT:
				if save_manager and not loot_id.is_empty():
					if String(save_manager.equipped_shop_weapon_id).is_empty():
						save_manager.equip_shop_weapon(loot_id)
				elif equipped_weapon.is_empty():
					equipped_weapon = item_name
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
	if inventory[item_name]["kind"] != LOOT_TABLE.ItemKind.EQUIPMENT:
		return false

	var new_weapon := "" if equipped_weapon == item_name else item_name
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var item: Dictionary = inventory.get(new_weapon, {})
		var weapon_id := String(item.get("shop_id", item.get("loot_id", "")))
		if not save_manager.equip_shop_weapon(weapon_id):
			return false
		if equipped_weapon == new_weapon:
			return true
	equipped_weapon = new_weapon
	saved_equipped_weapon = equipped_weapon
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

	var source_counts: Dictionary = item.get("source_counts", {})
	if not source_counts.is_empty():
		if not _consume_tracked_consumable_source(item, source_counts):
			return 0
	elif not _consume_legacy_consumable_source(item):
		return 0

	var healed := mini(max_hp - current_hp, int(item["heal"]))
	current_hp += healed
	item["quantity"] -= 1
	if item["quantity"] == 0:
		inventory.erase(item_name)
	saved_inventory = inventory.duplicate(true)
	saved_hp = current_hp
	emit_stats()
	return healed

func _consume_tracked_consumable_source(item: Dictionary, source_counts: Dictionary) -> bool:
	var save_manager := get_node_or_null("/root/SaveManager")
	for source in ["shop", "loot", "untracked"]:
		for source_key in source_counts.keys():
			var key := String(source_key)
			var is_untracked := key == "untracked"
			if (source == "untracked") != is_untracked or (not is_untracked and not key.begins_with(source + ":")):
				continue
			if int(source_counts[key]) <= 0:
				continue
			if not is_untracked and save_manager:
				var item_id := key.substr(source.length() + 1)
				var consumed: bool = save_manager.consume_shop_potion(item_id) if source == "shop" else save_manager.consume_loot_item(item_id)
				if not consumed:
					push_error("Tidak dapat mengurangi stok potion tersimpan: %s" % item_id)
					return false
			source_counts[key] = int(source_counts[key]) - 1
			if int(source_counts[key]) <= 0:
				source_counts.erase(key)
			item["source_counts"] = source_counts
			return true
	return false

func _consume_legacy_consumable_source(item: Dictionary) -> bool:
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager == null:
		return true
	if item.has("shop_id"):
		return save_manager.consume_shop_potion(String(item["shop_id"]))
	if item.has("loot_id"):
		return save_manager.consume_loot_item(String(item["loot_id"]))
	return true

func notify(title: String, text: String) -> void:
	show_message.emit(title, text)

func emit_stats() -> void:
	stats_changed.emit(current_hp, max_hp, attack_damage, defense_bonus)
