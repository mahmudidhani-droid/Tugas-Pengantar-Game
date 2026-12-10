extends Node

const HERO_MENU_SCENE: PackedScene = preload("res://scenes/hero_menu.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const TEST_SAVE_PATH := "user://angel_of_hanhan_smoke_save.json"
const ANGEL_DISPLAY_PORTRAIT := "res://assets/Player/angel of hanhan/processed/tampilan_hero.png"
const ANGEL_ATTACK_3_PROCESSED := "res://assets/Player/angel of hanhan/processed/attack_03.png"
const ANGEL_ATTACK_3_SHA256 := "db995fd21e2543e25335a65cd6c775fb87087ed6abc5c257cfcdc57d1b6e34de"

class TrainingDummy:
	extends StaticBody2D

	var damage_received: int = 0

	func take_damage(amount: int) -> void:
		damage_received += amount

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _run() -> void:
	var save_manager: Node = get_tree().root.get_node("SaveManager")
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	save_manager.save_path_override = TEST_SAVE_PATH
	save_manager.load_progress()
	Player.reset_progress()

	if SHOP_ITEM_DATABASE.CHARACTER_ITEMS.has(HERO_DATABASE.ANGEL_OF_HANHAN_ID):
		_fail("Angel of Hanhan was added to the Shop skin catalog")
		return

	var hero_menu: Control = HERO_MENU_SCENE.instantiate()
	get_tree().root.add_child(hero_menu)
	await get_tree().process_frame
	var candidates: Array = hero_menu._get_candidates(save_manager)
	var angel_candidate: Dictionary
	for candidate in candidates:
		if String(candidate["id"]) == HERO_DATABASE.ANGEL_OF_HANHAN_ID:
			angel_candidate = candidate
			break
	if angel_candidate.is_empty():
		_fail("The free Angel of Hanhan is missing from the Hero selection list")
		return
	hero_menu._select_candidate(angel_candidate)
	var hero_preview := hero_menu.get_node("HeroPanel/HeroPreview") as TextureRect
	if hero_preview.texture == null or hero_preview.texture.resource_path != ANGEL_DISPLAY_PORTRAIT:
		_fail("The supplied full-body Angel portrait is not shown in the Hero preview")
		return
	if hero_preview.texture.resource_path != String(angel_candidate["portrait"]):
		_fail("The Angel portrait or its front-facing fallback is not shown in the Hero preview")
		return
	if hero_preview.texture.get_image().get_pixel(0, 0).a > 0.0:
		_fail("The Angel Hero preview background is not transparent")
		return
	if hero_menu.get_node("ChoiceDetails/ItemStats").text != "HP 300  ·  ATK 60  ·  DEF 50  ·  GRATIS":
		_fail("Angel of Hanhan base stats are not shown on the Hero page")
		return
	if hero_menu.get_node("ChoiceDetails/ApplyButton").text != "Gunakan":
		_fail("The free Angel hero does not have a usable selection action")
		return

	hero_menu._apply_selected_candidate()
	if String(save_manager.selected_playable_hero_id) != HERO_DATABASE.ANGEL_OF_HANHAN_ID:
		_fail("Selecting Angel did not persist the playable hero ID")
		return
	if save_manager.total_coins != 0:
		_fail("Selecting Angel unexpectedly charged the player")
		return

	var player: Player = PLAYER_SCENE.instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	if player.max_hp != 300 or player.current_hp != 300 or player.attack_damage != 60 or player.defense_bonus != 50:
		_fail("Angel runtime stats do not match HP 300, ATK 60, DEF 50")
		return
	var idle_position := player.global_position
	var idle_texture := player.sprite.texture
	if idle_texture == null or idle_texture.resource_path.get_file() != "down_01.png":
		_fail("Angel is not using the supplied front-facing frame for its still pose")
		return
	if player.active_hero_animations.get_frame_count(&"run") != 3 or player.active_hero_animations.get_frame_count(&"walk_down") != 3 or player.active_hero_animations.get_frame_count(&"walk_up") != 3:
		_fail("The provided directional Angel animation frames were not loaded")
		return
	if player.active_hero_animations.get_frame_texture(&"walk", 0).resource_path.get_file() != "side_01.png" or player.active_hero_animations.get_frame_texture(&"walk_down", 0).resource_path.get_file() != "down_01.png" or player.active_hero_animations.get_frame_texture(&"walk_up", 0).resource_path.get_file() != "up_01.png":
		_fail("Angel movement does not use the supplied side/front/back frames")
		return
	var down_image := player.active_hero_animations.get_frame_texture(&"idle", 0).get_image()
	if down_image.get_pixel(0, 0).a > 0.0:
		_fail("The supplied Angel animation frame still has an opaque background")
		return
	if player.active_hero_animations.get_frame_count(&"idle") != 1 or player.active_hero_animations.get_frame_count(&"idle_up") != 1 or player.active_hero_animations.get_frame_count(&"idle_side") != 1:
		_fail("Angel still cycles through moving frames while standing still")
		return
	await get_tree().physics_frame
	if not player.velocity.is_zero_approx() or not player.global_position.is_equal_approx(idle_position):
		_fail("Angel moves without directional input")
		return
	await get_tree().create_timer(0.6).timeout
	if not player.global_position.is_equal_approx(idle_position) or player.sprite.texture != idle_texture:
		_fail("Angel's still pose changes position or frame without directional input")
		return
	for action in Player.MOVEMENT_ACTIONS:
		Input.action_release(action)
	await get_tree().physics_frame
	Input.action_press("move_right")
	await get_tree().physics_frame
	if player.global_position.x <= idle_position.x:
		_fail("Angel does not move when directional input is pressed")
		return
	player._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.action_press("move_right")
	await get_tree().physics_frame
	if not player.velocity.is_zero_approx() or not player.movement_input_blocked:
		_fail("Angel kept moving on a held movement input after focus was lost")
		return
	Input.action_release("move_right")
	await get_tree().physics_frame
	if player.movement_input_blocked or not player.velocity.is_zero_approx():
		_fail("Movement input did not reset after the stuck key was released")
		return
	player.facing_direction = Vector2.DOWN
	player.attack_zone.position = player.facing_direction * 24.0
	if player.active_hero_animations.get_frame_count(&"holy_slash") != 9:
		_fail("The supplied Holy Slash animation frames were not loaded")
		return
	if player.active_hero_animations.get_frame_texture(&"holy_slash", 0).resource_path.get_file() != "row4_frame01.png":
		_fail("Holy Slash is not using the sword-swing frames from the supplied sheet")
		return
	var expected_counts := {&"hit": 1, &"death": 1, &"victory": 9, &"holy_effects": 9}
	for animation in expected_counts:
		if player.active_hero_animations.get_frame_count(animation) != expected_counts[animation]:
			_fail("Angel animation %s is missing frames" % animation)
			return
	for attack_index in range(1, 4):
		var attack_animation_name := StringName("attack_%d" % attack_index)
		var attack_texture := player.active_hero_animations.get_frame_texture(attack_animation_name, 0)
		if attack_texture == null or attack_texture.resource_path.get_file() != "attack_%02d.png" % attack_index:
			_fail("Angel combo attack %d is not using its supplied effect image" % attack_index)
			return
		if attack_texture.get_image().get_pixel(0, 0).a > 0.0:
			_fail("Angel combo attack %d still has an opaque background" % attack_index)
			return
	if FileAccess.get_sha256(ANGEL_ATTACK_3_PROCESSED) != ANGEL_ATTACK_3_SHA256:
		_fail("The latest supplied Angel attack 3 image is not the one used by the combo")
		return
	if player.active_hero_animations.get_frame_count(&"heaven_judgment") != 7:
		_fail("Heaven Judgment includes effect-only frames in the character animation")
		return
	player.facing_direction = Vector2.UP
	player._update_sprite()
	if player.hero_animation_name != &"idle_up":
		_fail("The back-facing idle frames are not selected when Angel faces up")
		return
	if not player.active_hero_animations.has_animation(&"divine_crescent") or not player.active_hero_animations.has_animation(&"heaven_judgment"):
		_fail("Angel skill animations are missing")
		return
	player.facing_direction = Vector2.DOWN
	player._update_sprite()

	player.attack_sfx.stream = null
	var training_dummies: Array[TrainingDummy] = []
	var basic_target := _create_dummy(player.global_position + Vector2(0.0, 24.0))
	training_dummies.append(basic_target)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.perform_attack()
	await get_tree().physics_frame
	if basic_target.damage_received != 60:
		_fail("Holy Slash dealt %d damage instead of 60" % basic_target.damage_received)
		return
	if player.hero_animation_name != &"attack_1" or player.sprite.texture.resource_path.get_file() != "attack_01.png":
		_fail("The first basic attack did not play the first supplied combo effect")
		return
	var expected_combo_damage := 60
	for expected_attack_index in [2, 3, 1]:
		player.perform_attack()
		await get_tree().physics_frame
		var expected_animation := StringName("attack_%d" % expected_attack_index)
		var expected_texture := "attack_%02d.png" % expected_attack_index
		if player.hero_animation_name != expected_animation or player.sprite.texture.resource_path.get_file() != expected_texture:
			_fail("Angel attack combo expected %s/%s but got %s/%s (attacking=%s, next=%d)" % [
				expected_animation,
				expected_texture,
				player.hero_animation_name,
				player.sprite.texture.resource_path.get_file(),
				player.is_attacking,
				player.angel_attack_combo_index
			])
			return
		expected_combo_damage += 60
		if basic_target.damage_received != expected_combo_damage:
			_fail("Angel combo effect %d damage was %d instead of %d" % [
				expected_attack_index,
				basic_target.damage_received,
				expected_combo_damage
			])
			return
	await get_tree().create_timer(0.55).timeout

	var crescent_target := _create_dummy(player.global_position + Vector2(0.0, 48.0))
	training_dummies.append(crescent_target)
	await get_tree().physics_frame
	player._use_angel_skill("angel_divine_crescent")
	await get_tree().physics_frame
	if crescent_target.damage_received != 90:
		_fail("Divine Crescent did not damage enemies in its forward area")
		return
	await get_tree().create_timer(0.65).timeout

	var wings_target := _create_dummy(player.global_position + Vector2(48.0, 0.0))
	training_dummies.append(wings_target)
	await get_tree().physics_frame
	player._use_angel_skill("angel_celestial_wings")
	await get_tree().physics_frame
	if wings_target.damage_received != 75:
		_fail("Celestial Wings did not damage enemies around the hero")
		return
	await get_tree().create_timer(0.8).timeout

	var ultimate_target := _create_dummy(player.global_position + Vector2(100.0, 0.0))
	training_dummies.append(ultimate_target)
	await get_tree().physics_frame
	player._use_angel_skill("angel_heaven_judgment")
	await get_tree().physics_frame
	if ultimate_target.damage_received != 180:
		_fail("Heaven Judgment did not damage enemies in its area")
		return

	var saved_file := FileAccess.open(TEST_SAVE_PATH, FileAccess.READ)
	if saved_file == null:
		_fail("Angel selection was not written to the save file")
		return
	var saved_data: Dictionary = JSON.parse_string(saved_file.get_as_text())
	saved_file.close()
	if String(saved_data.get("selected_playable_hero_id", "")) != HERO_DATABASE.ANGEL_OF_HANHAN_ID:
		_fail("The selected playable hero ID was not saved")
		return
	if Array(saved_data.get("owned_shop_skin_ids", [])).has(HERO_DATABASE.ANGEL_OF_HANHAN_ID):
		_fail("Angel was incorrectly recorded as a purchased Shop skin")
		return

	player.attack_sfx.stop()
	player.attack_sfx.stream = null
	player.queue_free()
	hero_menu.queue_free()
	for dummy in training_dummies:
		dummy.queue_free()
	await get_tree().process_frame
	save_manager.save_path_override = ""
	save_manager.load_progress()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	print("ANGEL_OF_HANHAN_SMOKE_OK")
	get_tree().quit(0)

func _create_dummy(position: Vector2) -> TrainingDummy:
	var dummy := TrainingDummy.new()
	dummy.collision_layer = 8
	dummy.collision_mask = 0
	dummy.position = position
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	collision.shape = shape
	dummy.add_child(collision)
	get_tree().root.add_child(dummy)
	return dummy

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
