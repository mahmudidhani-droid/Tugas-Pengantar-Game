extends Node

const LEVEL_SCENES := [
	"res://scenes/level_02.tscn",
	"res://scenes/level_03.tscn",
	"res://scenes/level_04.tscn",
	"res://scenes/level_05.tscn",
	"res://scenes/level_boss_02.tscn",
	"res://scenes/level_boss_03.tscn",
	"res://scenes/level_boss_04.tscn",
	"res://scenes/level_boss_05.tscn",
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_tree().root.get_node("SaveManager")
	for scene_path in LEVEL_SCENES:
		var level: Node = load(scene_path).instantiate()
		var switches: Array[LogicSwitch] = []
		_collect_switches(level, switches)
		for crystal in switches:
			if crystal.use_quiz_mode:
				var stale_claim := "%s::%s" % [scene_path, crystal.name]
				if not save_manager.claimed_crystal_reward_ids.has(stale_claim):
					save_manager.claimed_crystal_reward_ids.append(stale_claim)

		get_tree().root.add_child(level)
		await get_tree().process_frame
		for crystal in switches:
			if crystal.use_quiz_mode and crystal.quiz_passed != crystal.is_active:
				push_error("Saved crystal state must not activate %s in %s" % [crystal.name, scene_path])
				get_tree().quit(1)
				return

		level.queue_free()
		await get_tree().process_frame

	print("Crystal activation persistence smoke test passed")
	get_tree().quit(0)

func _collect_switches(node: Node, switches: Array[LogicSwitch]) -> void:
	if node is LogicSwitch:
		switches.append(node as LogicSwitch)
	for child in node.get_children():
		_collect_switches(child, switches)
