extends "res://tests/equipped_weapon_level_smoke.gd"

const HEROES := preload("res://scripts/playable_hero_database.gd")
const HERO_ID := HEROES.ANGEL_OF_HANHAN_ID
const SKILL_MULTIPLIERS := {
	"angel_divine_crescent": 1.5,
	"angel_celestial_wings": 1.25,
	"angel_heaven_judgment": 3.0
}

class DamageTarget extends StaticBody2D:
	var damage_received := 0

	func take_damage(amount: int) -> void:
		damage_received += amount

var _target_right: DamageTarget
var _target_down: DamageTarget
var _hero_menu: Control
var _hud: CanvasLayer
var _basic_checks := 0
var _skill_checks := 0

func _run() -> void:
	var save_manager := root.get_node("SaveManager")
	var weapon_ids := _prepare_weapon_fixture(save_manager)
	save_manager.complete_level_for_scene("res://scenes/level_boss_05.tscn")
	var loadout_ids := ITEMS.CHARACTER_ITEMS.keys()
	loadout_ids.append(HERO_ID)
	for skin_id in loadout_ids:
		save_manager.buy_shop_potion("small", 0)

	if change_scene_to_file(LEVEL) != OK:
		push_error("Could not open Level 1")
		quit(1)
		return
	await scene_changed
	player = current_scene.get_node("Player")
	player.attack_sfx.stream = null
	_hud = current_scene.get_node("HUD")
	_hero_menu = (load("res://scenes/hero_menu.tscn") as PackedScene).instantiate()
	_hero_menu.hide()
	current_scene.add_child(_hero_menu)
	_target_right = _add_target(Vector2.RIGHT)
	_target_down = _add_target(Vector2.DOWN)
	await _step(2)

	for skin_id in loadout_ids:
		var hero: bool = skin_id == HERO_ID
		var selected: bool = save_manager.select_playable_hero(skin_id) if hero else save_manager.equip_shop_skin(skin_id)
		if not selected or not save_manager.equip_shop_weapon(""):
			_failed("Could not prepare " + skin_id)
			break
		var definition: Dictionary = HEROES.get_hero(skin_id) if hero else ITEMS.CHARACTER_ITEMS[skin_id]
		var base_atk := int(definition.get("attack_damage", 25))
		var defense := int(definition["defense"])
		var hp := int(definition.get("max_hp", 100))
		_check_stats(base_atk, defense, hp, String(definition.get("weapon_name", "Kosong")), skin_id)
		_check_defense_and_potion(save_manager, defense, hp, skin_id)
		for weapon_id in weapon_ids:
			if not save_manager.equip_shop_weapon(weapon_id):
				_failed("Could not equip %s on %s" % [weapon_id, skin_id])
				break
			var weapon := ITEMS.get_weapon(weapon_id)
			var expected_atk := base_atk + int(weapon["attack"])
			var label := "%s / %s" % [skin_id, weapon_id]
			_check_stats(expected_atk, defense, hp, weapon["name"], label)
			await _check_basic_hit(weapon_id, expected_atk, label)
			if hero and _failures.is_empty():
				await _check_skills(weapon_id, expected_atk, label)
			if not _failures.is_empty():
				break
		if not _failures.is_empty():
			break

	if _failures.is_empty():
		await _check_skill_swap(save_manager)
	DirAccess.remove_absolute(save_manager.save_path_override)
	for failure in _failures:
		print("LOADOUT_STATS_FAIL ", failure)
	print("LOADOUT_STATS_CHECKS ", _basic_checks, " basic hits, ", _skill_checks, " skill hits; failures=", _failures.size())
	quit(0 if _failures.is_empty() and _basic_checks == 54 and _skill_checks == 27 else 1)

func _add_target(direction: Vector2) -> DamageTarget:
	var target := DamageTarget.new()
	target.position = player.position + direction * 24.0
	target.collision_layer = player.attack_zone.collision_mask
	target.collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 4.0
	collision.shape = shape
	target.add_child(collision)
	current_scene.add_child(target)
	return target

func _check_stats(atk: int, defense: int, hp: int, weapon_name: String, label: String) -> void:
	var hero_stats: Label = _hero_menu.get_node("Stats/TotalStats")
	if (player.attack_damage != atk or player.defense_bonus != defense or player.max_hp != hp
			or _hud.attack_label.text != "ATK: %d" % atk or _hud.defense_label.text != "DEF: %d" % defense
			or hero_stats.text != "HP %d   ·   ATK %d   ·   DEF %d" % [hp, atk, defense]
			or _hero_menu.current_weapon_label.text != weapon_name):
		_failed(label + " showed different equipment stats in the Hero menu, HUD, or Player")

func _check_defense_and_potion(save_manager: Node, defense: int, hp: int, label: String) -> void:
	player.current_hp = hp - 30
	var potion_before: int = save_manager.get_shop_potion_count("small")
	player.take_damage(40)
	var after_hit := hp - 30 - roundi(40.0 * (100 - defense) / 100.0)
	if player.current_hp != after_hit:
		_failed(label + " did not apply the shown defense to incoming damage")
	if player.use_consumable("Small Potion") != 20 or player.current_hp != after_hit + 20:
		_failed(label + " did not heal the amount described by Small Potion")
	if save_manager.get_shop_potion_count("small") != potion_before - 1:
		_failed(label + " did not deduct the potion from the saved inventory")

func _check_basic_hit(weapon_id: String, expected_atk: int, label: String) -> void:
	var right_before := _target_right.damage_received
	var down_before := _target_down.damage_received
	player.attack_zone.position = Vector2.DOWN * 24.0
	await _step(1)
	player.facing_direction = Vector2.RIGHT
	_send_attack(true)
	_send_attack(false)
	_basic_checks += 1
	var attack := player.attack_animation
	if attack == null or _target_right.damage_received - right_before != expected_atk or _target_down.damage_received != down_before:
		_failed(label + " did not deal the displayed ATK in the new facing direction")
		return
	_check_frame(label + " basic attack", weapon_id, Vector2.RIGHT)
	await attack.finished

func _check_skills(weapon_id: String, expected_atk: int, label: String) -> void:
	for skill_id in SKILL_MULTIPLIERS:
		player.skill_cooldowns.clear()
		var right_before := _target_right.damage_received
		var down_before := _target_down.damage_received
		player._use_angel_skill(skill_id)
		var expected := roundi(expected_atk * float(SKILL_MULTIPLIERS[skill_id]))
		var attack := player.attack_animation
		var expected_behind := 0 if skill_id == "angel_divine_crescent" else expected
		_skill_checks += 1
		if (attack == null or _target_right.damage_received - right_before != expected
				or _target_down.damage_received - down_before != expected_behind):
			_failed("%s / %s did not apply %d damage in its skill area" % [label, skill_id, expected])
			return
		_check_frame(label + " skill " + skill_id, weapon_id, Vector2.RIGHT)
		await _step(12)
		_check_frame(label + " skill " + skill_id, weapon_id, Vector2.RIGHT)
		await attack.finished

func _check_skill_swap(save_manager: Node) -> void:
	player.skill_cooldowns.clear()
	player._use_angel_skill("angel_heaven_judgment")
	var old_attack := player.attack_animation
	var old_effects := player.active_skill_effects.duplicate()
	if old_attack == null or old_effects.is_empty():
		_failed("No Angel skill effect was active before switching the weapon")
		return
	if not save_manager.equip_shop_weapon("weapon_iron") or old_attack.is_valid() or player.is_attacking:
		_failed("Switching Angel's weapon did not close the previous skill")
		return
	for effect in old_effects:
		if is_instance_valid(effect) and effect.is_visible_in_tree():
			_failed("A previous Angel skill effect stayed visible after switching weapons")
			return
	_check_frame("Angel after switching weapons during a skill", "weapon_iron", Vector2.RIGHT)
