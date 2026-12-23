extends SceneTree

const LEVEL := "res://scenes/level_01.tscn"
const ITEMS := preload("res://scripts/shop_item_database.gd")
const EQUIPPED_FRAMES := preload("res://scripts/player_equipped_frames.gd")
const MOVE_INPUTS := {
	Vector2.RIGHT: &"move_right",
	Vector2.LEFT: &"move_left",
	Vector2.UP: &"move_up",
	Vector2.DOWN: &"move_down"
}

var player: Player
var spawn: Vector2
var _failures: Array[String] = []
var _checks := 0
var _unarmed_checks := 0
var _largest_gap := 0.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := LEVEL if args.is_empty() else "res://scenes/%s.tscn" % args[0]
	var level_id := scene_path.get_file().get_basename().to_upper()
	var save_manager := root.get_node("SaveManager")
	var weapon_ids := _prepare_weapon_fixture(save_manager)

	if change_scene_to_file(scene_path) != OK:
		push_error("Could not load " + scene_path)
		quit(1)
		return
	await scene_changed
	player = current_scene.get_node("Player")
	player.attack_sfx.stream = null
	spawn = player.global_position

	for skin_id in ITEMS.CHARACTER_ITEMS:
		if not save_manager.equip_shop_skin(skin_id):
			_failed("Could not equip %s" % skin_id)
			break
		await _check_unarmed_skin(skin_id)
		if not _failures.is_empty():
			break
		for weapon_id in weapon_ids:
			if not save_manager.equip_shop_weapon(weapon_id):
				_failed("Could not equip %s" % weapon_id)
				break
			await _attack_while_moving(skin_id, weapon_id, false)
			await _attack_while_moving(skin_id, weapon_id, true)
		print(level_id, "_LOADOUT ", skin_id, " covered ", weapon_ids.size(), " weapons")

	_move(Vector2.ZERO)
	DirAccess.remove_absolute(save_manager.save_path_override)
	print(level_id, "_UNARMED_CHECKS ", _unarmed_checks)
	print(level_id, "_GRIP_CHECKS ", _checks, " max_gap_px=", _largest_gap, " failures=", _failures.size())
	if not _failures.is_empty():
		for failure in _failures.slice(0, 15):
			print(level_id, "_FAIL ", failure)
	quit(0 if _failures.is_empty() else 1)

func _prepare_weapon_fixture(save_manager: Node) -> Array[String]:
	save_manager.save_path_override = "user://equipped_weapon_level_%d.json" % OS.get_process_id()
	save_manager.load_progress()
	for skin_id in ITEMS.CHARACTER_ITEMS:
		if not save_manager.owned_shop_skin_ids.has(skin_id):
			save_manager.owned_shop_skin_ids.append(skin_id)
	var weapon_ids: Array[String] = []
	for weapon_id in ITEMS.WEAPON_ITEMS:
		save_manager.owned_shop_weapon_ids.append(weapon_id)
		weapon_ids.append(weapon_id)
	for item_id in ITEMS.LOOT_ITEMS:
		if ITEMS.LOOT_ITEMS[item_id]["type"] == "weapon":
			save_manager.add_loot_item(item_id)
			weapon_ids.append(item_id)
	return weapon_ids

func _check_unarmed_skin(skin_id: String) -> void:
	player.equipped_weapon = ""
	player.is_attacking = false
	player.is_angel_basic_attacking = false
	player._update_equipped_weapon_visual()
	var effect: Sprite2D = player.attack_visual.get_node("Effect")
	var weapon: Sprite2D = player.attack_visual.weapon_sprite
	for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		player.facing_direction = direction
		player.perform_attack()
		var tween: Tween = player.attack_animation
		var context := "%s unarmed facing %s" % [skin_id, direction]
		_unarmed_checks += 1
		if tween == null:
			_failed(context + " did not start an attack")
			return
		if effect.visible:
			_failed(context + " rendered the unwanted round effect")
			tween.kill()
			return
		if weapon.visible:
			_failed(context + " rendered a weapon without one equipped")
			tween.kill()
			return
		if player.active_hero_animations == null and player._uses_flying_skin() and player.skin_attack_pose == &"":
			_failed(context + " did not keep the native skin attack frame")
			tween.kill()
			return
		await tween.finished

func _attack_while_moving(skin_id: String, weapon_id: String, flying: bool) -> void:
	var context := "%s / %s / %s" % [skin_id, weapon_id, "flight" if flying else "walk"]
	_move(Vector2.ZERO)
	await _step(3)
	# Trials share the room and its enemies, but do not carry damage from previous loadouts.
	player.current_hp = player.max_hp
	player.global_position = spawn
	player.reset_physics_interpolation()
	var strike_direction := _takeoff_direction() if flying else Vector2.RIGHT
	_move(strike_direction)
	await _step(36 if flying else 3)
	if (player.global_position - spawn).dot(strike_direction) <= 0.0:
		_failed(context + " did not move along the floor")
	if _is_flying() != flying:
		_failed(context + " did not enter the expected locomotion frame")
	_send_attack(true)
	await _step(1)
	_send_attack(false)
	if not player.is_attacking:
		_failed(context + " did not start an attack through input")
	var turn_axis := strike_direction.orthogonal()
	for direction in [strike_direction, -strike_direction, turn_axis, -turn_axis]:
		_move(direction)
		for frame in range(2):
			await _step(1)
			if not player.is_attacking or player.facing_direction != direction or _is_flying() != flying:
				_failed("%s lost its motion or attack while turning to %s" % [context, direction])
			var angle_error := absf(angle_difference(deg_to_rad(player.attack_visual.weapon_base_angle), strike_direction.angle()))
			if angle_error > 0.01:
				_failed("%s changed the active strike direction while turning to %s" % [context, direction])
			_check_frame(context, weapon_id, direction)
	_move(Vector2.ZERO)
	for frame in range(36):
		if not player.is_attacking:
			break
		await _step(1)
		_check_frame(context + " after releasing movement", weapon_id, player.facing_direction)

func _takeoff_direction() -> Vector2:
	# Their spawn lanes narrow beside water, lava, pillars, or platform edges.
	if current_scene.scene_file_path.get_file() in ["level_03.tscn", "level_05.tscn", "level_boss_02.tscn", "level_boss_05.tscn"]:
		return Vector2.UP
	return Vector2.LEFT

func _check_frame(context: String, weapon_id: String, direction: Vector2) -> void:
	_checks += 1
	var visual = player.attack_visual
	var equipped := visual.weapon_sprite as Sprite2D
	var frame := player.equipped_body_frame
	var texture: Texture2D = player.sprite.texture
	var file := texture.resource_path.get_file()
	var clean_atlas := texture is AtlasTexture and String(texture.atlas.resource_path).begins_with("res://assets/Player/equipped/")
	var clean_back := file == "tampilan_belakang_01.png" and player.active_skin_id != "skin_mage_knight"
	if frame.is_empty() or not (clean_atlas or clean_back) or player.hero_effect_sprite.visible or player.skin_attack_pose != &"":
		_failed("%s rendered the built-in weapon or slash while facing %s" % [context, direction])
		return
	if not equipped.is_visible_in_tree() or equipped.texture.resource_path != ITEMS.get_weapon(weapon_id)["icon"]:
		_failed("%s rendered the wrong weapon while facing %s" % [context, direction])
		return

	var hand: Vector2 = frame["hand"]
	var size := texture.get_size()
	if player.sprite.flip_h:
		hand.x = size.x - hand.x
	var hand_world := player.sprite.to_global(hand - size * 0.5 + player.sprite.offset)
	var grip: Vector2 = visual.ICON_GRIPS[equipped.texture.resource_path.get_file()][0]
	var weapon_size := equipped.texture.get_size()
	var grip_world := equipped.to_global(grip * weapon_size - weapon_size * 0.5 + equipped.offset)
	var gap := hand_world.distance_to(grip_world)
	_largest_gap = maxf(_largest_gap, gap)
	if gap > 0.1:
		_failed("%s grip is %.2f px off the hand when facing %s" % [context, gap, direction])

	var tip: Vector2 = visual.ICON_GRIPS[equipped.texture.resource_path.get_file()][1]
	var tip_world := equipped.to_global(tip * weapon_size - weapon_size * 0.5 + equipped.offset)
	var blade_vector := tip_world - grip_world
	var expected_blade_angle := deg_to_rad(visual.current_swing_angle())
	var blade_angle_error := absf(angle_difference(expected_blade_angle, blade_vector.angle()))
	if blade_angle_error > 0.01:
		_failed("%s blade angle differs by %.4f rad while facing %s" % [context, blade_angle_error, direction])
	var blade_length_error := absf(blade_vector.length() - visual.weapon_blade_px)
	if blade_length_error > 0.1:
		_failed("%s blade length differs by %.2f px while facing %s" % [context, blade_length_error, direction])

func _is_flying() -> bool:
	var frames := player.active_hero_animations if player._is_dragon_knight() else player.active_skin_views
	var original := frames.get_frame_texture(&"fly", 0)
	return player.sprite.texture == EQUIPPED_FRAMES.get_frame(original).get("texture")

func _move(direction: Vector2) -> void:
	for action in MOVE_INPUTS.values():
		Input.action_release(action)
	if MOVE_INPUTS.has(direction):
		Input.action_press(MOVE_INPUTS[direction])

func _send_attack(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"attack"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _step(frames: int) -> void:
	for frame in range(frames):
		await physics_frame
	await process_frame

func _failed(message: String) -> void:
	_failures.append(message)
