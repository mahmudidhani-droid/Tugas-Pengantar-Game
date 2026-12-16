extends Node

const LEVEL_SCENES: Array[String] = [
	"res://scenes/level_02.tscn",
	"res://scenes/level_03.tscn",
	"res://scenes/level_04.tscn",
	"res://scenes/level_05.tscn"
]
const CRYSTAL_NAMES: Array[String] = [
	"SwitchA",
	"SwitchB",
	"EnemySwitch1",
	"EnemySwitch2",
	"TrapSwitchNOT"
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
		var expected_crystals: Array[String] = CRYSTAL_NAMES
		if level_scene_path == "res://scenes/level_04.tscn":
			expected_crystals = ["SwitchA", "EnemySwitch1", "EnemySwitch2"]
		var level_number := level_scene_path.get_file().get_basename().right(2).to_int()
		var seen_questions := {}
		var level := (load(level_scene_path) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		await get_tree().process_frame
		level.get_node("HUD").queue_free()
		await get_tree().process_frame

		var portal := level.get_node("LevelPortal") as LevelPortal
		if portal.required_crystal_switches.size() != expected_crystals.size():
			_fail("%s must gate its boss portal on all %d quiz crystals" % [level_scene_path, expected_crystals.size()])
			return
		if portal.are_required_crystals_active():
			_fail("%s boss portal should start locked" % level_scene_path)
			return

		# Alternate crystals and consume both the authored cards and generated retries.
		for index in range(30):
			var crystal := level.get_node(expected_crystals[index % expected_crystals.size()]) as LogicSwitch
			var question := _request_question(crystal)
			if not _check_new_question(question, level_number, seen_questions):
				return
			crystal.cancel_quiz(String(question["id"]))

		for index in range(expected_crystals.size()):
			var crystal := level.get_node(expected_crystals[index]) as LogicSwitch
			if not crystal.use_quiz_mode or crystal.is_active or crystal.quiz_passed:
				_fail("%s should require a fresh quiz for %s on every visit" % [level_scene_path, crystal.name])
				return
			var question := _request_question(crystal)
			if not _check_new_question(question, level_number, seen_questions):
				return

			crystal.resolve_quiz(String(question["id"]), true)
			if not crystal.is_active or not crystal.quiz_passed:
				_fail("%s did not activate after the correct answer at %s" % [level_scene_path, crystal.name])
				return
			var progress := portal.get_crystal_activation_progress()
			if progress.x != index + 1 or progress.y != expected_crystals.size():
				_fail("%s portal reported incorrect crystal progress: %s/%s" % [level_scene_path, progress.x, progress.y])
				return
			if portal.are_required_crystals_active() != (index == expected_crystals.size() - 1):
				_fail("%s portal unlocked before all crystals were answered" % level_scene_path)
				return

		level.queue_free()
		await get_tree().process_frame

		var boss_path := "res://scenes/level_boss_%02d.tscn" % level_number
		var boss_room := (load(boss_path) as PackedScene).instantiate()
		get_tree().root.add_child(boss_room)
		boss_room.get_node("HUD").queue_free()
		await get_tree().process_frame
		for index in range(30):
			var crystal := boss_room.get_node("SwitchA" if index % 2 == 0 else "SwitchB") as LogicSwitch
			var question := _request_question(crystal)
			if not _check_new_question(question, level_number, seen_questions):
				return
			crystal.cancel_quiz(String(question["id"]))
		boss_room.queue_free()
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
		for crystal_name in expected_crystals:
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

	print("Unique room and boss quiz draws, retries, level timers and portal replay passed")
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

func _check_new_question(question: Dictionary, level_number: int, seen_questions: Dictionary) -> bool:
	if question.is_empty() or not String(question["id"]).begins_with("level_%d_" % level_number):
		_fail("Level %d returned a missing question or used another level's bank" % level_number)
		return false
	var id := String(question["id"])
	var prompt := String(question["question"])
	if seen_questions.has(id) or seen_questions.has(prompt):
		_fail("Level %d repeated question %s" % [level_number, id])
		return false
	var options: Array = question["options"]
	var correct_answer := int(question["correct_answer"])
	if options.size() != 4 or correct_answer < 0 or correct_answer >= options.size():
		_fail("Question %s has an invalid set of options" % id)
		return false
	for option in options:
		if options.count(option) != 1:
			_fail("Question %s repeated an answer option" % id)
			return false
	if not is_equal_approx(float(question["time_limit"]), 15.0 + 5.0 * (level_number - 2)):
		_fail("Level %d used the wrong quiz time" % level_number)
		return false
	seen_questions[id] = true
	seen_questions[prompt] = true
	return true

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
