extends Node

const LEVEL_SCENES: Array[String] = [
	"res://scenes/level_04.tscn"
]
const CRYSTAL_NAMES: Array[String] = [
	"SwitchA",
	"EnemySwitch1",
	"EnemySwitch2"
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_node("/root/SaveManager")
	var test_scene_path := get_tree().current_scene.scene_file_path
	for crystal_name in CRYSTAL_NAMES:
		var reward_id := "%s::%s" % [test_scene_path, crystal_name]
		if not save_manager.claimed_crystal_reward_ids.has(reward_id):
			save_manager.claimed_crystal_reward_ids.append(reward_id)

	for level_scene_path in LEVEL_SCENES:
		var level := (load(level_scene_path) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		await get_tree().process_frame
		level.get_node("HUD").queue_free()
		await get_tree().process_frame

		var portal := level.get_node("LevelPortal") as LevelPortal
		if portal.required_crystal_switches.size() != CRYSTAL_NAMES.size():
			_fail("%s must gate its boss portal on all four quiz crystals" % level_scene_path)
			return
		if portal.are_required_crystals_active():
			_fail("%s boss portal should start locked" % level_scene_path)
			return

		for index in range(CRYSTAL_NAMES.size()):
			var crystal := level.get_node(CRYSTAL_NAMES[index]) as LogicSwitch
			if not crystal.use_quiz_mode or crystal.is_active or crystal.quiz_passed:
				_fail("%s should require a fresh quiz for %s on every visit" % [level_scene_path, crystal.name])
				return
			var question := _request_question(crystal)
			if question.is_empty():
				_fail("%s did not provide a question for %s" % [level_scene_path, crystal.name])
				return

			crystal.resolve_quiz(String(question["id"]), true)
			if not crystal.is_active or not crystal.quiz_passed:
				_fail("%s did not activate after the correct answer at %s" % [level_scene_path, crystal.name])
				return
			var progress := portal.get_crystal_activation_progress()
			if progress.x != index + 1 or progress.y != CRYSTAL_NAMES.size():
				_fail("%s portal reported incorrect crystal progress: %s/%s" % [level_scene_path, progress.x, progress.y])
				return
			if portal.are_required_crystals_active() != (index == CRYSTAL_NAMES.size() - 1):
				_fail("%s portal unlocked before all four crystals were answered" % level_scene_path)
				return

		level.queue_free()
		await get_tree().process_frame

		var replay := (load(level_scene_path) as PackedScene).instantiate()
		get_tree().root.add_child(replay)
		await get_tree().process_frame
		replay.get_node("HUD").queue_free()
		await get_tree().process_frame
		var replay_portal := replay.get_node("LevelPortal") as LevelPortal
		if replay_portal.are_required_crystals_active():
			_fail("%s replay incorrectly reused prior crystal progress" % level_scene_path)
			return
		for crystal_name in CRYSTAL_NAMES:
			var crystal := replay.get_node(crystal_name) as LogicSwitch
			if crystal.is_active or crystal.quiz_passed:
				_fail("%s replay skipped the quiz at %s" % [level_scene_path, crystal.name])
				return
			var replay_question := _request_question(crystal)
			if replay_question.is_empty():
				_fail("%s replay did not provide another question at %s" % [level_scene_path, crystal.name])
				return
			crystal.cancel_quiz(String(replay_question["id"]))

		replay.queue_free()
		await get_tree().process_frame

	print("Crystal quiz replay and boss portal gate smoke test passed")
	get_tree().quit(0)

func _request_question(crystal: LogicSwitch) -> Dictionary:
	var captured_question: Array[Dictionary] = [{}]
	crystal.quiz_requested.connect(
		func(_source: Node, question: Dictionary) -> void:
			captured_question[0] = question,
		CONNECT_ONE_SHOT
	)
	crystal.interact()
	return captured_question[0]

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
