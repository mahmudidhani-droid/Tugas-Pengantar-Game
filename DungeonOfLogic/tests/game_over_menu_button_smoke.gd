extends SceneTree

const LEVEL_SCENE := "res://scenes/level_01.tscn"
const BOSS_SCENE := "res://scenes/level_boss.tscn"
const VICTORY_SCENE := "res://scenes/game_over_ui.tscn"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const SHOP_SCENE := "res://scenes/shop_ui.tscn"

var test_save_path := "user://level_reward_smoke_%d.json" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var legacy_save := FileAccess.open(test_save_path, FileAccess.WRITE)
	if legacy_save == null:
		_fail("Could not create the temporary legacy save")
		return
	legacy_save.store_string(JSON.stringify({
		"version": 2,
		"total_coins": 175,
		"completed_level_ids": ["level_1"],
		"claimed_level_reward_ids": ["level_1"],
		"claimed_crystal_reward_ids": ["level_1:test_crystal"]
	}))
	legacy_save.close()
	var saves := root.get_node("SaveManager")
	saves.save_path_override = test_save_path
	saves.load_progress()

	var game_timer := root.get_node("GameTimer")
	var expected_balance := 175
	for reward in [100, 50]:
		if change_scene_to_file(LEVEL_SCENE) != OK:
			_fail("Could not replay Level 1")
			return
		await scene_changed
		await process_frame
		await process_frame
		if change_scene_to_file(BOSS_SCENE) != OK:
			_fail("Could not open the Level 1 boss room")
			return
		await scene_changed
		if saves.total_coins != expected_balance:
			_fail("A completion reward was granted before defeating the boss")
			return
		if reward == 50:
			game_timer._elapsed_msec = 300_000
		current_scene.get_node("LogicBoss").die()
		await scene_changed
		expected_balance += reward
		if current_scene.scene_file_path != VICTORY_SCENE or saves.total_coins != expected_balance:
			_fail("The Level 1 replay did not credit the expected boss reward")
			return
		if current_scene.get_node("CoinRewardValue").text != "+50" or current_scene.get_node("CompletionBonusValue").text != "+%d Koin" % (reward - 50):
			_fail("The victory summary did not reflect the credited reward")
			return

		var victory_script: Script = current_scene.get_script()
		victory_script.trigger_victory(self, BOSS_SCENE)
		await process_frame
		saves.load_progress()
		if saves.total_coins != expected_balance or saves.get_completed_count() != 1 or not saves.is_level_unlocked("level_2"):
			_fail("The save did not persist exactly one reward per replay and preserve progression")
			return
		if not saves.is_crystal_reward_claimed("level_1:test_crystal"):
			_fail("The existing crystal reward history was not preserved")
			return
		var menu_button := current_scene.get_node("BtnMenuUtama") as Button
		await _click(menu_button.get_global_rect().get_center())
		if current_scene == null or current_scene.scene_file_path != MAIN_MENU_SCENE:
			_fail("Victory screen's Menu Utama button did not return to the main menu")
			return

	var shop_button := current_scene.get_node("BtnShopIcon") as Button
	await _click(shop_button.get_global_rect().get_center())
	if current_scene == null or current_scene.scene_file_path != SHOP_SCENE:
		_fail("Could not open the Shop after the replay")
		return
	await process_frame
	if current_scene.get_node("CoinValueMask/CoinBalance").text != str(expected_balance):
		_fail("The Shop did not display the updated balance")
		return
	print("Victory replay rewards, saved balance, and main-menu button smoke test passed")
	_finish(0)

func _click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = motion.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	click.pressed = false
	root.push_input(click, true)
	await process_frame

func _fail(message: String) -> void:
	push_error(message)
	_finish(1)

func _finish(exit_code: int) -> void:
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	quit(exit_code)
