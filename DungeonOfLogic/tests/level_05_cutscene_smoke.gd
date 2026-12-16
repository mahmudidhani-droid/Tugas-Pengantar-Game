extends Node

const CHIP_NAME := "Chip NAND"
const BOSS_SCENE := "res://scenes/level_boss_05.tscn"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _run() -> void:
	for scene_path in [
		"res://scenes/level_01.tscn",
		"res://scenes/level_02.tscn",
		"res://scenes/level_03.tscn",
		"res://scenes/level_04.tscn",
		"res://scenes/level_boss.tscn",
		"res://scenes/level_boss_02.tscn",
		"res://scenes/level_boss_03.tscn",
		"res://scenes/level_boss_04.tscn",
		"res://scenes/level_boss_05.tscn"
	]:
		var level := (load(scene_path) as PackedScene).instantiate()
		var level_portal := level.get_node_or_null("LevelPortal")
		if level_portal and level_portal.get("transition_cutscene"):
			push_error("The Level 5 intro cutscene must not be enabled in " + scene_path)
			get_tree().quit(1)
			return
		level.free()

	var level_five := (load("res://scenes/level_05.tscn") as PackedScene).instantiate()
	var portal := level_five.get_node("LevelPortal")
	if portal.get("transition_cutscene") == null or portal.get("target_scene") != BOSS_SCENE:
		push_error("Level 5 portal must play its cutscene before opening the Level 5 boss map")
		get_tree().quit(1)
		return

	get_tree().root.add_child(level_five)
	get_tree().current_scene = level_five
	await get_tree().process_frame
	var player := level_five.get_node("Player") as Player
	player.inventory.clear()
	if int(portal.call("interact")) != ERR_UNAUTHORIZED or get_tree().paused:
		push_error("The Level 5 portal should remain locked without the boss chip")
		get_tree().quit(1)
		return

	player.inventory[CHIP_NAME] = {"name": CHIP_NAME}
	if int(portal.call("interact")) != ERR_UNAUTHORIZED or get_tree().paused:
		push_error("The Level 5 portal should remain locked until every crystal quiz is passed")
		get_tree().quit(1)
		return
	for crystal_name in ["SwitchA", "SwitchB", "EnemySwitch1", "EnemySwitch2", "TrapSwitchNOT"]:
		var crystal := level_five.get_node(crystal_name) as LogicSwitch
		crystal.quiz_passed = true
		crystal.set_input_state(true)

	var playback_started_msec := Time.get_ticks_msec()
	player.inventory.erase(CHIP_NAME)
	if int(portal.call("interact")) != ERR_UNAUTHORIZED or get_tree().paused:
		push_error("Level 5 should still require the boss chip after the crystal quizzes are passed")
		get_tree().quit(1)
		return
	player.inventory[CHIP_NAME] = {"name": CHIP_NAME}
	if int(portal.call("interact")) != OK:
		push_error("Level 5 portal should accept the player with the boss chip")
		get_tree().quit(1)
		return
	await get_tree().process_frame

	var cutscene := get_tree().root.get_node_or_null("BossLevelFiveCutscene")
	var video_player := cutscene.get_node_or_null("Video") as VideoStreamPlayer if cutscene else null
	if video_player == null or not video_player.is_playing() or not get_tree().paused or player.controls_enabled:
		push_error("The Level 5 cutscene did not start while pausing gameplay")
		get_tree().quit(1)
		return
	if video_player.stream.resource_path != "res://assets/cutscenes/spoile_bos_lv5.ogv":
		push_error("The Level 5 intro should play the submitted boss video")
		get_tree().quit(1)
		return

	var timeout := Timer.new()
	timeout.one_shot = true
	timeout.wait_time = 15.0
	timeout.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(timeout)
	timeout.start()
	while get_tree().current_scene.scene_file_path != BOSS_SCENE and not timeout.is_stopped():
		await get_tree().process_frame
	timeout.queue_free()

	if get_tree().current_scene.scene_file_path != BOSS_SCENE:
		var playback_position := video_player.stream_position if is_instance_valid(video_player) else -1.0
		push_error("Level 5 cinematic did not finish in time (position=%.2f)" % playback_position)
		get_tree().paused = false
		get_tree().quit(1)
		return

	if Time.get_ticks_msec() - playback_started_msec < 5000:
		push_error("The Level 5 boss map loaded before the replacement cinematic had time to finish")
		get_tree().quit(1)
		return

	await get_tree().process_frame
	if get_tree().paused:
		push_error("Level 5 should enter the boss map after cinematic playback finishes")
		get_tree().paused = false
		get_tree().quit(1)
		return

	print("Level 5 cutscene transition smoke test passed")
	get_tree().quit(0)
