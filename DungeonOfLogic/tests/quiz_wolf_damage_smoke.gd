extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().process_frame

	var crystal := level.get_node("SwitchA") as LogicSwitch
	if not crystal._spawn_guard():
		push_error("Could not spawn the Level 3 quiz wolf")
		get_tree().quit(1)
		return
	await get_tree().process_frame

	var wolf := instance_from_id(crystal.guard_instance_id) as LogicEnemy
	if wolf == null or wolf.max_hp != 50 or wolf.damage_per_hit != 0:
		push_error("Quiz wolf should have 50 HP and receive uncapped player damage")
		get_tree().quit(1)
		return

	wolf.take_damage(45)
	if wolf.current_hp != 5:
		push_error("A 45-damage player attack should leave the 50-HP quiz wolf with 5 HP")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.2).timeout

	level.queue_free()
	await get_tree().process_frame
	print("Quiz wolf damage smoke test passed")
	get_tree().quit(0)
