extends Node

const LEVEL_PATHS := [
	"res://scenes/level_02.tscn",
	"res://scenes/level_03.tscn",
	"res://scenes/level_04.tscn",
	"res://scenes/level_05.tscn"
]
const CRYSTALS := ["SwitchA", "SwitchB", "EnemySwitch1", "EnemySwitch2", "TrapSwitchNOT"]
const CATEGORY := {2: "Logika Dasar", 3: "Logika Menengah", 4: "Logika Lanjutan", 5: "Logika Tantangan"}

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	for level_path in LEVEL_PATHS:
		var level_no: int = String(level_path).get_file().get_basename().right(2).to_int()
		if not _validate_bank(level_no):
			return
		QuizDatabase.begin_level_session(level_no)
		var needed: Array = CRYSTALS.duplicate()
		if level_no == 4:
			needed = ["SwitchA", "EnemySwitch1", "EnemySwitch2"]
		var level := (load(level_path) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		await get_tree().process_frame
		var hud := level.get_node_or_null("HUD")
		if hud:
			hud.queue_free()
		await get_tree().process_frame
		var portal := level.get_node("LevelPortal") as LevelPortal
		if portal.required_crystal_switches.size() != needed.size() or portal.are_required_crystals_active():
			_fail("Level %d crystal gate setup changed" % level_no)
			return

		var answered := {}
		var first := level.get_node(needed[0]) as LogicSwitch
		var missed := {}
		var q: Dictionary
		var qid: String
		for _i in range(4):
			q = _request(first)
			if not _validate_question(q, level_no):
				return
			qid = String(q.id)
			if missed.has(qid):
				_fail("A missed question repeated on the same crystal at level %d" % level_no)
				return
			missed[qid] = true
			if _i == 0:
				first.resolve_quiz(qid, false)
				if not first.is_locked or first.guard_instance_id == 0:
					_fail("Wrong answer did not lock the crystal and spawn its guard at level %d" % level_no)
					return
				var guard := instance_from_id(first.guard_instance_id) as Node
				if guard == null:
					_fail("Wrong-answer guard could not be found at level %d" % level_no)
					return
				guard.queue_free()
				await get_tree().process_frame
				if first.is_locked:
					_fail("Crystal did not unlock after the wrong-answer guard left at level %d" % level_no)
					return
			else:
				first.cancel_quiz(qid)
		q = _request(first)
		if not _validate_question(q, level_no):
			return
		qid = String(q.id)
		if missed.has(qid):
			_fail("A missed question returned to the same crystal at level %d" % level_no)
			return
		first.resolve_quiz(qid, true)
		answered[qid] = true
		if not QuizDatabase.was_answered_in_level(qid):
			_fail("Correct answer was not recorded for level %d" % level_no)
			return

		for i in range(1, needed.size()):
			var crystal := level.get_node(needed[i]) as LogicSwitch
			q = _request(crystal)
			if not _validate_question(q, level_no):
				return
			qid = String(q.id)
			if answered.has(qid):
				_fail("A correctly answered question repeated at level %d" % level_no)
				return
			crystal.resolve_quiz(qid, true)
			answered[qid] = true
			var progress := portal.get_crystal_activation_progress()
			if progress.x != i + 1 or progress.y != needed.size():
				_fail("Crystal gate progress is incorrect at level %d" % level_no)
				return
			if portal.are_required_crystals_active() != (i == needed.size() - 1):
				_fail("Portal unlock timing is incorrect at level %d" % level_no)
				return

		level.queue_free()
		await get_tree().process_frame
		var boss_path := "res://scenes/level_boss_%02d.tscn" % level_no
		var boss := (load(boss_path) as PackedScene).instantiate()
		get_tree().root.add_child(boss)
		await get_tree().process_frame
		hud = boss.get_node_or_null("HUD")
		if hud:
			hud.queue_free()
		await get_tree().process_frame
		var boss_crystal := boss.get_node("SwitchA") as LogicSwitch
		var boss_q := _request(boss_crystal)
		if not _validate_question(boss_q, level_no):
			return
		if answered.has(String(boss_q.id)):
			_fail("Boss reused a correctly answered level-%d question" % level_no)
			return
		boss_crystal.cancel_quiz(String(boss_q.id))
		var boss_q2 := _request(boss_crystal)
		if not _validate_question(boss_q2, level_no):
			return
		if String(boss_q.id) == String(boss_q2.id):
			_fail("Boss repeated an unanswered question on the same crystal at level %d" % level_no)
			return
		boss_crystal.cancel_quiz(String(boss_q2.id))
		boss.queue_free()
		await get_tree().process_frame

		var replay := (load(level_path) as PackedScene).instantiate()
		get_tree().root.add_child(replay)
		await get_tree().process_frame
		hud = replay.get_node_or_null("HUD")
		if hud:
			hud.queue_free()
		await get_tree().process_frame
		var replay_crystal := replay.get_node(needed[0]) as LogicSwitch
		var seen := {}
		for _i in range(20):
			q = QuizDatabase.draw_for_room(replay, replay_crystal)
			if not _validate_question(q, level_no):
				return
			qid = String(q.id)
			if seen.has(qid):
				_fail("Level replay repeated a question on one crystal at level %d" % level_no)
				return
			seen[qid] = true
		if seen.size() != 20 or not QuizDatabase.draw_for_room(replay, replay_crystal).is_empty():
			_fail("Level %d replay did not reset to its 20-question bank" % level_no)
			return
		replay.queue_free()
		await get_tree().process_frame

	print("PDF banks, random retry rules, boss reuse and level-session reset passed")
	get_tree().quit(0)

func _validate_bank(level_no: int) -> bool:
	if not QuizDatabase.QUESTION_CATEGORIES.has(level_no) or QuizDatabase.QUESTION_CATEGORIES[level_no] != CATEGORY[level_no]:
		_fail("Incorrect category mapping at level %d" % level_no)
		return false
	var bank: Array = QuizDatabase.QUESTION_BANKS[level_no]
	if bank.size() != 20:
		_fail("Level %d does not have exactly 20 PDF questions" % level_no)
		return false
	for entry in bank:
		if entry.size() != 5:
			_fail("Level %d has a question without four choices" % level_no)
			return false
	return true

func _validate_question(q: Dictionary, level_no: int) -> bool:
	if q.is_empty():
		_fail("No question available at level %d" % level_no)
		return false
	var qid := String(q.id)
	if not qid.begins_with("level_%d_pdf_" % level_no):
		_fail("Question came from the wrong level bank: %s" % qid)
		return false
	var index := qid.get_slice("_", 3).to_int() - 1
	var entry: Array = QuizDatabase.QUESTION_BANKS[level_no][index]
	var options: Array = q.options
	if String(q.question) != String(entry[0]) or options.size() != 4:
		_fail("Question did not match the PDF bank at level %d" % level_no)
		return false
	if String(options[int(q.correct_answer)]) != String(entry[1]):
		_fail("Correct option is incorrect for %s" % qid)
		return false
	var actual_options: Array = options.duplicate()
	var expected_options: Array = entry.slice(1)
	actual_options.sort()
	expected_options.sort()
	if actual_options != expected_options:
		_fail("Answer choices do not match the PDF bank for %s" % qid)
		return false
	return is_equal_approx(float(q.time_limit), 15.0 + 5.0 * float(level_no - 2))

func _request(crystal: LogicSwitch) -> Dictionary:
	var captured: Array[Dictionary] = [{}]
	crystal.quiz_requested.connect(func(_source: Node, question: Dictionary) -> void: captured[0] = question, CONNECT_ONE_SHOT)
	crystal.interact()
	return captured[0]

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
