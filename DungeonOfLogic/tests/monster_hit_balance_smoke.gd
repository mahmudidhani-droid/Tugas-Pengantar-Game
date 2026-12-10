extends Node

const FLAME_SWORD_DAMAGE := 45
const QUIZ_GUARD_HIT_DAMAGE := 5

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_tree().root.get_node("SaveManager")
	save_manager.selected_playable_hero_id = ""
	var player: Player = load("res://scenes/player.tscn").instantiate()
	get_tree().root.add_child(player)
	player.inventory["Flame Sword"] = {"attack": 20}
	player.equipped_weapon = "Flame Sword"
	if player.attack_damage != FLAME_SWORD_DAMAGE:
		push_error("Damage Flame Sword harus tetap 45 seperti semula")
		get_tree().quit(1)
		return

	for scene_path in [
		"res://scenes/level_02.tscn",
		"res://scenes/level_03.tscn",
		"res://scenes/level_04.tscn",
		"res://scenes/level_05.tscn",
		"res://scenes/level_boss_02.tscn",
		"res://scenes/level_boss_03.tscn",
		"res://scenes/level_boss_04.tscn",
		"res://scenes/level_boss_05.tscn"
	]:
		var level: Node = load(scene_path).instantiate()
		get_tree().root.add_child(level)
		await get_tree().process_frame
		var switches := level.find_children("*", "LogicSwitch", true)
		if switches.is_empty():
			push_error("Quiz switches not found: " + scene_path)
			get_tree().quit(1)
			return
		var expected_quiz_damage := QUIZ_GUARD_HIT_DAMAGE
		if scene_path in ["res://scenes/level_03.tscn", "res://scenes/level_04.tscn", "res://scenes/level_05.tscn"]:
			expected_quiz_damage = 0
		for switch_node in switches:
			if int(switch_node.quiz_enemy_max_hp) != 50 or int(switch_node.quiz_enemy_damage_per_hit) != expected_quiz_damage:
				push_error("Wrong-answer guardian has unexpected damage settings: " + scene_path)
				get_tree().quit(1)
				return
		if scene_path.contains("level_boss_"):
			var boss_node = level.find_child("LogicBoss", true, false)
			if boss_node == null or int(boss_node.max_hp) != 150:
				push_error("Boss HP should remain 150 in " + scene_path)
				get_tree().quit(1)
				return
		level.queue_free()
		await get_tree().process_frame

	var level_one: Node = load("res://scenes/level_01.tscn").instantiate()
	get_tree().root.add_child(level_one)
	await get_tree().process_frame
	for switch_node in level_one.find_children("*", "LogicSwitch", true):
		if int(switch_node.quiz_enemy_max_hp) != 150 or int(switch_node.quiz_enemy_damage_per_hit) != 0:
			push_error("Level 1 guardian settings should remain unchanged")
			get_tree().quit(1)
			return
	level_one.queue_free()
	await get_tree().process_frame

	var level_two: Node = load("res://scenes/level_02.tscn").instantiate()
	get_tree().root.add_child(level_two)
	await get_tree().process_frame
	var switch: LogicSwitch = level_two.get_node("SwitchA")
	if not switch._spawn_guard():
		push_error("Could not spawn the Level 2 wrong-answer guardian")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	var guard := instance_from_id(switch.guard_instance_id) as LogicEnemy
	if guard == null or guard.max_hp != 50 or guard.damage_per_hit != QUIZ_GUARD_HIT_DAMAGE:
		push_error("Spawned wrong-answer guardian did not receive its configured stats")
		get_tree().quit(1)
		return
	guard.take_damage(player.attack_damage)
	if guard.current_hp != 50 - QUIZ_GUARD_HIT_DAMAGE:
		push_error("Flame Sword hit should deal 5 to the wrong-answer guardian only")
		get_tree().quit(1)
		return
	level_two.queue_free()
	await get_tree().process_frame

	var level_five: Node = load("res://scenes/level_05.tscn").instantiate()
	get_tree().root.add_child(level_five)
	await get_tree().process_frame
	var level_five_switch: LogicSwitch = level_five.get_node("SwitchA")
	if level_five_switch.quiz_enemy_damage_per_hit != 0 or not level_five_switch._spawn_guard():
		push_error("Level 5 guardian should allow full weapon damage")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	var level_five_guard := instance_from_id(level_five_switch.guard_instance_id) as LogicEnemy
	if level_five_guard == null or level_five_guard.damage_per_hit != 0:
		push_error("Level 5 guardian did not receive the uncapped damage setting")
		get_tree().quit(1)
		return
	await level_five_guard.take_damage(player.attack_damage)
	if level_five_guard.current_hp != level_five_guard.max_hp - FLAME_SWORD_DAMAGE:
		push_error("Level 5 Flame Sword hit should deal its full 45 damage")
		get_tree().quit(1)
		return
	level_five.queue_free()
	await get_tree().process_frame

	var ordinary_enemy: LogicEnemy = load("res://scenes/logic_enemy.tscn").instantiate()
	ordinary_enemy.use_logic_shield = false
	get_tree().root.add_child(ordinary_enemy)
	ordinary_enemy.take_damage(player.attack_damage)
	if ordinary_enemy.current_hp != ordinary_enemy.max_hp - FLAME_SWORD_DAMAGE:
		push_error("Flame Sword damage was incorrectly capped against a normal enemy")
		get_tree().quit(1)
		return

	var boss: Node = load("res://scenes/logic_boss.tscn").instantiate()
	boss.shield_gate = 0
	get_tree().root.add_child(boss)
	boss.take_damage(player.attack_damage)
	if boss.current_hp != boss.max_hp - FLAME_SWORD_DAMAGE:
		push_error("Flame Sword damage was incorrectly capped against a boss")
		get_tree().quit(1)
		return

	print("Monster hit balance smoke test passed")
	get_tree().quit(0)
