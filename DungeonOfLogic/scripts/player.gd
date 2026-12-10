extends CharacterBody2D
class_name Player

signal stats_changed(hp: int, max_hp: int, atk: int, defense: int)
signal show_message(title: String, text: String)

const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const ATTACK_VISUAL := preload("res://scripts/player_attack_visual.gd")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const DEFAULT_SKIN_VIEWS: SpriteFrames = preload("res://assets/Player/knight_directions.tres")
const SKIN_DIRECTIONS := {
	Vector2.DOWN: &"down",
	Vector2.LEFT: &"left",
	Vector2.RIGHT: &"right",
	Vector2.UP: &"up"
}
const WALK_STEP_DURATION := 0.28
const ATTACK_DURATION := 0.2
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
var angel_attack_combo_index: int = 0
var is_angel_basic_attacking: bool = false
var skill_cooldowns: Dictionary[String, float] = {}
var attack_damage: int:
	get:
		if active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID:
			return base_attack_damage
		var weapon: Dictionary = inventory.get(equipped_weapon, {})
		return calculate_attack_damage(base_attack_damage, int(weapon.get("attack", 0)))
var defense_bonus: int:
	get:
		if active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID:
			return int(PLAYABLE_HERO_DATABASE.get_hero(active_playable_hero_id)["defense"])
		var skin: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(active_skin_id, {})
		return calculate_defense_bonus(int(skin.get("defense", 0)))
var facing_direction: Vector2 = Vector2.DOWN
var walk_time: float = 0.0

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
var active_skin_views: SpriteFrames

@onready var interaction_zone: Area2D = $InteractionZone
@onready var attack_zone: Area2D = $AttackZone
@onready var attack_visual: ATTACK_VISUAL = $AttackVisual
@onready var sprite: Sprite2D = $Sprite2D
@onready var default_sprite_scale: Vector2 = sprite.scale
@onready var default_sprite_height: float = sprite.texture.get_height()
@onready var default_sprite_offset: Vector2 = sprite.offset
@onready var attack_sfx: AudioStreamPlayer = $AttackSFX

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
	saved_equipped_weapon = snapshot["equipped_weapon"]
	saved_inventory = snapshot["inventory"].duplicate(true)

func _ready() -> void:
	add_to_group("player")
	inventory = saved_inventory.duplicate(true)
	equipped_weapon = saved_equipped_weapon
	_apply_saved_shop_items()
	if saved_hp_hero_id != active_playable_hero_id:
		saved_hp = max_hp
		saved_hp_hero_id = active_playable_hero_id
	current_hp = clampi(saved_hp, 0, max_hp)
	var current_scene := get_tree().current_scene
	if current_scene and not level_start_progress.has(current_scene.scene_file_path):
		level_start_progress[current_scene.scene_file_path] = {
			"hp": saved_hp,
			"equipped_weapon": saved_equipped_weapon,
			"inventory": saved_inventory.duplicate(true)
		}
	emit_stats()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		movement_input_blocked = true
		for action in MOVEMENT_ACTIONS:
			Input.action_release(action)
		velocity = Vector2.ZERO
		walk_time = 0.0
	elif what == NOTIFICATION_PAUSED:
		_set_interaction_hint(null)

func _physics_process(delta: float) -> void:
	for skill_id in skill_cooldowns.keys():
		skill_cooldowns[skill_id] = maxf(0.0, float(skill_cooldowns[skill_id]) - delta)
	if not controls_enabled or is_knocked_out:
		velocity = Vector2.ZERO
		move_and_slide()
		walk_time = 0.0
		_update_sprite(delta)
		return

	if movement_input_blocked:
		for action in MOVEMENT_ACTIONS:
			if Input.is_action_pressed(action):
				velocity = Vector2.ZERO
				move_and_slide()
				walk_time = 0.0
				_update_sprite(delta)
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
		attack_zone.position = facing_direction * 24.0
		walk_time = fmod(walk_time + delta, WALK_STEP_DURATION / (1.45 if is_running else 1.0))
	else:
		walk_time = 0.0
	_update_sprite(delta)

func _apply_saved_shop_items(save_manager_override: Node = null) -> void:
	var save_manager := save_manager_override if save_manager_override else get_node_or_null("/root/SaveManager")
	if save_manager == null:
		return

	active_playable_hero_id = String(save_manager.selected_playable_hero_id)
	var hero_definition: Dictionary = PLAYABLE_HERO_DATABASE.get_hero(active_playable_hero_id)
	if hero_definition.is_empty():
		active_playable_hero_id = ""
		max_hp = DEFAULT_MAX_HP
		base_attack_damage = BASE_ATTACK_DAMAGE
		active_hero_animations = null
	else:
		max_hp = int(hero_definition["max_hp"])
		base_attack_damage = int(hero_definition["attack_damage"])
		active_hero_animations = PLAYABLE_HERO_DATABASE.get_angel_animation_frames()

	for item_name in inventory.keys():
		if inventory[item_name].has("shop_id") or inventory[item_name].has("loot_id"):
			inventory.erase(item_name)
	equipped_weapon = ""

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
			_add_potion_inventory_item(item_name, definition, quantity, "loot", String(loot_id))

	for potion_id in SHOP_ITEM_DATABASE.POTION_ITEMS:
		var quantity: int = save_manager.get_shop_potion_count(potion_id)
		if quantity <= 0:
			continue
		var definition: Dictionary = SHOP_ITEM_DATABASE.POTION_ITEMS[potion_id]
		var item_name: String = definition["name"]
		_add_potion_inventory_item(item_name, definition, quantity, "shop", String(potion_id))
	saved_inventory = inventory.duplicate(true)
	saved_equipped_weapon = equipped_weapon
	var skin_definition: Dictionary = SHOP_ITEM_DATABASE.CHARACTER_ITEMS.get(save_manager.equipped_shop_skin_id, {})
	active_skin_id = String(save_manager.equipped_shop_skin_id)
	active_skin_texture = load(String(skin_definition["icon"])) as Texture2D if not skin_definition.is_empty() else null
	active_skin_views = DEFAULT_SKIN_VIEWS
	if skin_definition.has("views"):
		var skin_views := load(String(skin_definition["views"])) as SpriteFrames
		if skin_views:
			active_skin_views = skin_views
	var front_texture: Texture2D
	if active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID and active_hero_animations:
		front_texture = active_hero_animations.get_frame_texture(&"idle", 0)
	else:
		front_texture = active_skin_views.get_frame_texture(&"down", 0)
	if front_texture:
		sprite.scale = default_sprite_scale * (default_sprite_height / maxf(1.0, front_texture.get_height()))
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
			sprite.texture = active_skin_views.get_frame_texture(direction, frame_index % frame_count)
			sprite.flip_h = false
			return
	if active_skin_texture:
		sprite.texture = active_skin_texture
		var source_height := maxf(1.0, walk_frames[0].get_size().y)
		var skin_height := maxf(1.0, active_skin_texture.get_size().y)
		sprite.scale = default_sprite_scale * (source_height / skin_height)
	else:
		sprite.texture = walk_frames[frame_index % walk_frames.size()]
		sprite.scale = default_sprite_scale

func _set_angel_animation_frame(animation_name: StringName, frame_index: int) -> void:
	if not active_hero_animations.has_animation(animation_name):
		return
	var frame_count := active_hero_animations.get_frame_count(animation_name)
	if frame_count <= 0:
		return
	var texture := active_hero_animations.get_frame_texture(animation_name, frame_index % frame_count)
	if texture == null:
		return
	sprite.texture = texture
	sprite.scale = default_sprite_scale * (default_sprite_height / maxf(1.0, texture.get_height()))
	var is_combo_attack := animation_name in [&"attack_1", &"attack_2", &"attack_3"]
	var facing_sign := -1.0 if facing_direction.x < 0.0 else 1.0
	sprite.offset = default_sprite_offset + Vector2(30.0 * facing_sign, 0.0) if is_combo_attack else default_sprite_offset
	sprite.flip_h = facing_direction.x < 0.0 and animation_name in [&"walk", &"run", &"idle_side", &"holy_slash", &"divine_crescent", &"attack_1", &"attack_2", &"attack_3"]

func _update_sprite(delta: float = 0.0) -> void:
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
		sprite.position.y = -roundf(sin(PI * walk_time / WALK_STEP_DURATION))
		return
	_set_sprite_frame(0)
	sprite.position.y = -roundf(sin(PI * walk_time / WALK_STEP_DURATION))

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

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or is_knocked_out:
		return

	if event.is_action_pressed("interact"):
		var closest_area := _get_nearest_interactable()
		if closest_area:
			closest_area.interact()
	elif event.is_action_pressed("attack"):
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
	var is_angel := active_playable_hero_id == PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID
	if is_attacking and (not is_angel or not is_angel_basic_attacking):
		return
	is_attacking = true
	if is_angel:
		var duration := 0.5
		if is_angel_basic_attacking and attack_animation:
			attack_animation.kill()
		is_angel_basic_attacking = true
		var attack_animation_name := StringName("attack_%d" % (angel_attack_combo_index + 1))
		angel_attack_combo_index = (angel_attack_combo_index + 1) % 3
		_start_angel_action(attack_animation_name, duration)
		attack_animation = create_tween()
		attack_animation.tween_interval(duration)
		attack_animation.tween_callback(_finish_attack)
		attack_sfx.play()
		for body in attack_zone.get_overlapping_bodies():
			if body.has_method("take_damage"):
				body.take_damage(attack_damage)
		return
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
	is_angel_basic_attacking = false
	hero_animation_name = &""
	hero_animation_elapsed = 0.0
	hero_animation_duration = 0.0

func _start_angel_action(animation_name: StringName, duration: float) -> void:
	hero_animation_name = animation_name
	hero_animation_elapsed = 0.0
	hero_animation_duration = duration
	if active_hero_animations and active_hero_animations.has_animation(animation_name):
		_set_angel_animation_frame(animation_name, 0)

func _use_angel_skill(skill_id: String) -> void:
	if not controls_enabled or is_knocked_out or is_attacking:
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
	is_attacking = true
	_start_angel_action(StringName(skill["animation"]), duration)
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
	_damage_with_angel_shape(shape, center, facing_direction.angle(), damage)

func _damage_angel_radius(radius: float, damage: int) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	_damage_with_angel_shape(shape, global_position, 0.0, damage)

func _damage_with_angel_shape(shape: Shape2D, center: Vector2, shape_angle: float, damage: int) -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(shape_angle, center)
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
	if inventory[item_name]["kind"] != LOOT_TABLE.ItemKind.EQUIPMENT:
		return false

	equipped_weapon = "" if equipped_weapon == item_name else item_name
	saved_equipped_weapon = equipped_weapon
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var equipped_item: Dictionary = inventory.get(equipped_weapon, {})
		save_manager.equip_shop_weapon(String(equipped_item.get("shop_id", equipped_item.get("loot_id", ""))))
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
