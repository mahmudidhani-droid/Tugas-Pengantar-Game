extends Node

const HERO_MENU_SCENE: PackedScene = preload("res://scenes/hero_menu.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const TEST_SAVE_PATH := "user://dark_knight_smoke_save.json"

const EXPECTED_FRAMES := {
	&"idle": ["tampilan_kanan_01.png"],
	&"idle_side": ["tampilan_kanan_01.png"],
	&"idle_left": ["tampilan_kiri_01.png"],
	&"idle_up": ["tampilan_belakang_01.png"],
	&"walk": ["gerakan_01.png"],
	&"run": ["gerakan_01.png"],
	&"walk_left": ["tampilan_kiri_01.png"],
	&"walk_down": ["tampilan_kanan_01.png"],
	&"walk_up": ["tampilan_belakang_01.png"],
	&"fly": ["terbang_01.png"],
	&"fly_up": ["terbang_01.png"],
	&"fly_down": ["terbang_01.png"],
	&"attack_1": ["serangan_01.png"],
	&"attack_2": ["serangan_02.png"],
	&"attack_3": ["serangan_03.png"],
	&"attack_left_1": ["serangan_kiri_01.png"],
	&"attack_left_2": ["serangan_kiri_02.png"],
	&"attack_left_3": ["serangan_kiri_03.png"],
	&"hit": ["tampilan_kanan_01.png"],
	&"death": ["tampilan_kanan_01.png"]
}

class TrainingDummy:
	extends StaticBody2D

	var damage_received: int = 0

	func take_damage(amount: int) -> void:
		damage_received += amount

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _content_height_ratio(texture: Texture2D) -> float:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var min_y := image.get_height()
	var max_y := -1
	for y in range(0, image.get_height(), 2):
		for x in range(0, image.get_width(), 2):
			if image.get_pixel(x, y).a >= 0.5:
				min_y = min(min_y, y)
				max_y = max(max_y, y)
	if max_y < 0:
		return 0.0
	return float(max_y - min_y + 2) / float(image.get_height())

func _visible_height(texture: Texture2D) -> int:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	return image.get_used_rect().size.y

func _visible_bottom(player: Player) -> float:
	var texture: Texture2D = player.sprite.texture
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var bounds := image.get_used_rect()
	return player.sprite.position.y + (float(bounds.end.y) - texture.get_height() * 0.5) * player.sprite.scale.y

func _content_body_ratio(texture: Texture2D) -> float:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var width := image.get_width()
	var height := image.get_height()
	var x0 := int(width * 0.25)
	var x1 := int(width * 0.75)
	var body := 0
	for x in range(x0, x1 + 1):
		var min_y := height
		var max_y := -1
		for y in range(0, height, 2):
			if image.get_pixel(x, y).a >= 0.5:
				min_y = min(min_y, y)
				max_y = max(max_y, y)
		if max_y >= 0:
			body = max(body, max_y - min_y + 2)
	if body <= 0:
		return 0.0
	return float(body) / float(height)

func _run() -> void:
	var save_manager: Node = get_tree().root.get_node("SaveManager")
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	save_manager.save_path_override = TEST_SAVE_PATH
	save_manager.load_progress()
	save_manager.complete_level_for_scene("res://scenes/level_boss_05.tscn")
	Player.reset_progress()
	save_manager.equipped_shop_skin_id = "skin_dark_knight"

	var hero_menu: Control = HERO_MENU_SCENE.instantiate()
	get_tree().root.add_child(hero_menu)
	await get_tree().process_frame
	var candidates: Array = hero_menu._get_candidates(save_manager)
	var has_angel := false
	for candidate in candidates:
		if String(candidate["id"]) == "dragon_knight":
			_fail("Dragon Knight is still selectable in the Hero menu")
			return
		if String(candidate["id"]) == HERO_DATABASE.ANGEL_OF_HANHAN_ID:
			has_angel = true
	if not has_angel:
		_fail("Angel of Hanhan disappeared from the Hero menu")
		return
	hero_menu._set_preview_for_skin("skin_dark_knight")
	var hero_preview := hero_menu.get_node("HeroPanel/HeroPreview") as TextureRect
	if hero_preview.texture == null or hero_preview.texture.resource_path.get_file() != "tampilan_kanan_01.png":
		_fail("The Dark Knight character display does not use the new normalized front frame")
		return
	hero_menu.queue_free()
	await get_tree().process_frame

	var player: Player = PLAYER_SCENE.instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	if player.active_playable_hero_id != "":
		_fail("No playable hero should be active for the Dark Knight skin")
		return
	if player.active_skin_id != "skin_dark_knight":
		_fail("The Dark Knight skin was not applied")
		return
	if player.active_hero_animations == null:
		_fail("The Dark Knight skin did not receive the dragon-style animations")
		return
	if player.max_hp != 100 or player.current_hp != 100 or player.attack_damage != 25 or player.defense_bonus != 15:
		_fail("Dark Knight stats do not match default HP 100, ATK 25, skin DEF 15")
		return
	var frames: SpriteFrames = player.active_hero_animations
	var body_ratios := {}
	for animation in EXPECTED_FRAMES:
		var expected: Array = EXPECTED_FRAMES[animation]
		if frames.get_frame_count(animation) != expected.size():
			_fail("Dark Knight animation %s has %d frames instead of %d" % [animation, frames.get_frame_count(animation), expected.size()])
			return
		for frame_index in expected.size():
			var texture := frames.get_frame_texture(animation, frame_index)
			if texture == null or texture.resource_path.get_file() != expected[frame_index]:
				_fail("Dark Knight animation %s frame %d is not %s" % [animation, frame_index, expected[frame_index]])
				return
			if _content_height_ratio(texture) > 0.99:
				_fail("Dark Knight frame %s content is clipped by its canvas" % expected[frame_index])
				return
			body_ratios[animation] = _content_body_ratio(texture)
			var body_ratio: float = body_ratios[animation]
			if body_ratio < 0.80 or body_ratio > 0.95:
				_fail("Dark Knight frame %s body height ratio %.3f is outside the constant 0.80-0.95 range" % [expected[frame_index], body_ratio])
				return
			if texture.get_image().get_pixel(0, 0).a > 0.0:
				_fail("Dark Knight frame %s has an opaque background" % expected[frame_index])
				return
	var max_body_ratio: float = body_ratios.values().max()
	var min_body_ratio: float = body_ratios.values().min()
	if max_body_ratio - min_body_ratio > 0.05:
		_fail("Dark Knight body height varies across frames: %.3f to %.3f" % [min_body_ratio, max_body_ratio])
		return
	if player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "tampilan_kanan_01.png":
		_fail("The Dark Knight skin does not use the supplied appearance frame for its still pose")
		return

	var start_position := player.global_position
	var idle_visible_height := float(_visible_height(player.sprite.texture)) * player.sprite.scale.y
	var idle_visible_bottom := _visible_bottom(player)
	for action in Player.MOVEMENT_ACTIONS:
		Input.action_release(action)
	await get_tree().physics_frame
	Input.action_press("move_right")
	await get_tree().physics_frame
	if player.hero_animation_name != &"walk":
		_fail("The Dark Knight does not start a short move with the walk animation")
		return
	if player.sprite.flip_h:
		_fail("The right-facing walk frame is incorrectly mirrored to face left")
		return
	if player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "gerakan_01.png":
		_fail("Moving right does not use the supplied right-facing walk frame")
		return
	if absf(float(_visible_height(player.sprite.texture)) * player.sprite.scale.y - idle_visible_height) > 0.01:
		_fail("The Dark Knight visibly grows when transitioning from idle to the right-facing walk frame")
		return
	if absf(_visible_bottom(player) - idle_visible_bottom) > 1.01:
		_fail("The Dark Knight's feet shift when transitioning to the right-facing walk frame")
		return
	if player.global_position.x <= start_position.x:
		_fail("The Dark Knight does not move when directional input is pressed")
		return
	for index in 35:
		await get_tree().physics_frame
	if player.hero_animation_name != &"fly":
		_fail("The Dark Knight does not switch to flying after one walk step")
		return
	if player.sprite.flip_h:
		_fail("Flying right must show the right-facing fly frame without mirroring")
		return
	if absf(float(_visible_height(player.sprite.texture)) * player.sprite.scale.y - idle_visible_height) > 0.01:
		_fail("The Dark Knight visibly grows when transitioning from walk to flight")
		return
	if absf(_visible_bottom(player) - idle_visible_bottom) > 1.01:
		_fail("The Dark Knight's feet shift when transitioning from walk to flight")
		return
	Input.action_release("move_right")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if player.hero_animation_name != &"idle_side" or player.dragon_move_steps != 0:
		_fail("The Dark Knight does not return to a still pose and reset its steps after stopping")
		return

	Input.action_press("move_left")
	await get_tree().physics_frame
	if player.hero_animation_name != &"walk_left":
		_fail("Moving left does not use the supplied left-facing frame animation")
		return
	if player.sprite.flip_h:
		_fail("The left-facing movement frame must not be mirrored")
		return
	if player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "tampilan_kiri_01.png":
		_fail("Moving left does not display tampilan_kiri_01.png")
		return
	for index in 35:
		await get_tree().physics_frame
	if player.hero_animation_name != &"fly":
		_fail("The repeated walk bout does not switch to flying after one step")
		return
	if not player.sprite.flip_h:
		_fail("Flying left must mirror the fly frame to face left")
		return
	Input.action_release("move_left")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if player.hero_animation_name != &"idle_left" or player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "tampilan_kiri_01.png":
		_fail("Idling while facing left does not use the supplied left-facing appearance")
		return
	Input.action_press("move_up")
	await get_tree().physics_frame
	if player.hero_animation_name != &"walk_up" or player.sprite.texture.resource_path.get_file() != "tampilan_belakang_01.png":
		_fail("Moving up does not use the supplied back view frame")
		return
	Input.action_release("move_up")
	Input.action_press("move_down")
	await get_tree().physics_frame
	if player.hero_animation_name != &"walk_down" or player.sprite.texture.resource_path.get_file() != "tampilan_kanan_01.png":
		_fail("Moving down does not use the supplied front view frame")
		return
	Input.action_release("move_down")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if player.hero_animation_name != &"idle":
		_fail("The Dark Knight does not return to its still pose after stopping")
		return
	player._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().physics_frame

	player.facing_direction = Vector2.DOWN
	player.attack_zone.position = player.facing_direction * 24.0
	player.attack_sfx.stream = null
	var dummy := TrainingDummy.new()
	dummy.collision_layer = 8
	dummy.collision_mask = 0
	dummy.position = player.global_position + Vector2(0.0, 24.0)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	collision.shape = shape
	dummy.add_child(collision)
	get_tree().root.add_child(dummy)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.perform_attack()
	await get_tree().physics_frame
	if dummy.damage_received != 25:
		_fail("Dark Knight attack 1 dealt %d damage instead of 25" % dummy.damage_received)
		return
	if player.hero_animation_name != &"attack_1":
		_fail("The first basic attack did not play the Dark Knight combo")
		return
	if player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "serangan_01.png":
		_fail("Attack 1 does not show its supplied attack image on the character")
		return
	if absf(float(_visible_height(player.sprite.texture)) * player.sprite.scale.y - idle_visible_height) > 0.01:
		_fail("The Dark Knight visibly grows when transitioning from idle to attack")
		return
	if player.hero_effect_sprite.visible:
		_fail("The Dark Knight attack is covered by a duplicate display layer")
		return
	var expected_effects := {2: "serangan_02.png", 3: "serangan_03.png", 1: "serangan_01.png"}
	for expected_attack_index in expected_effects:
		player.perform_attack()
		await get_tree().physics_frame
		var expected_animation := StringName("attack_%d" % expected_attack_index)
		if player.hero_animation_name != expected_animation:
			_fail("Dark Knight combo expected %s but got %s" % [expected_animation, player.hero_animation_name])
			return
		if player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != expected_effects[expected_attack_index]:
			_fail("Dark Knight combo %d does not show %s" % [expected_attack_index, expected_effects[expected_attack_index]])
			return
	player.perform_attack()
	await get_tree().create_timer(0.55).timeout
	if player.hero_effect_sprite.visible:
		_fail("The Dark Knight attack display layer stays visible after the combo ends")
		return
	if player.sprite.texture != null and player.sprite.texture.resource_path.get_file().begins_with("serangan"):
		_fail("The Dark Knight character does not return to its appearance after the combo ends")
		return

	player.facing_direction = Vector2.LEFT
	player.perform_attack()
	await get_tree().physics_frame
	if player.sprite.flip_h or player.hero_animation_name != &"attack_left_3" or player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "serangan_kiri_03.png":
		_fail("Attacking while facing left does not use the left-facing attack frame without mirroring")
		return
	player.facing_direction = Vector2.RIGHT
	player.perform_attack()
	await get_tree().physics_frame
	if player.sprite.flip_h or player.hero_animation_name != &"attack_1" or player.sprite.texture == null or player.sprite.texture.resource_path.get_file() != "serangan_01.png":
		_fail("Attacking while facing right does not use the right-facing attack frame")
		return

	player.queue_free()
	dummy.queue_free()
	await get_tree().process_frame
	save_manager.save_path_override = ""
	save_manager.load_progress()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	print("DARK_KNIGHT_SMOKE_OK")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
