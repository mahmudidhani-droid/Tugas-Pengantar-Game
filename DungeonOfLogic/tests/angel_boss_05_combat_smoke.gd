extends Node

const LEVEL_SCENE: PackedScene = preload("res://scenes/level_boss_05.tscn")
const AREA_DAMAGE := 40
const MELEE_DAMAGE := 15
const AREA_CHARGE := 1
const AREA_WAVE := 2
const FLYING := 3
const MELEE_FIRST := 4
const MELEE_SECOND := 5
const AREA_RETREAT := 7
class TestPlayer:
	extends Node2D

	var damage_taken: int = 0

	func take_damage(amount: int) -> void:
		damage_taken += amount

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := LEVEL_SCENE.instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss := level.get_node("LogicBoss") as AngelBossLevel5
	var boss_sprite := boss.get_node("Sprite2D") as Sprite2D
	if boss.area_attack_radius != Vector2(210.0, 180.0):
		_fail("Area attack coverage should match the expanded arena-sized radius")
		return
	var player := TestPlayer.new()
	player.name = "BossCombatTestPlayer"
	player.add_to_group("player")
	level.add_child(player)
	(level.get_node("Player") as Player).remove_from_group("player")
	boss.area_attack_timer = 0.0
	boss.attack_cooldown = 100.0

	player.global_position = boss.global_position + Vector2(220.0, 0.0)
	boss.combat_state = FLYING
	await get_tree().physics_frame
	if boss.combat_state != FLYING or boss_sprite.texture.resource_path.get_file() != "terbang_kanan_kiri2.png":
		_fail("Boss did not use the right-facing flight pose while chasing a distant player")
		return
	if _any_area_sprite_visible(boss):
		_fail("Area attack started while the boss was flying")
		return

	boss.global_position = Vector2(320.0, 168.0)
	player.global_position = boss.global_position + Vector2(220.0, 0.0)
	boss.combat_state = AngelBossLevel5.CombatState.HUNTING
	boss.area_attack_timer = 0.0
	await get_tree().physics_frame
	if boss.combat_state != FLYING or boss.velocity.dot(player.global_position - boss.global_position) <= 0.0:
		_fail("Boss retreated for its area attack instead of approaching a distant player")
		return

	boss.global_position = Vector2(320.0, 168.0)
	player.global_position = boss.global_position + Vector2(80.0, 0.0)
	boss.combat_state = AngelBossLevel5.CombatState.HUNTING
	boss.area_attack_timer = 0.0
	var area_start_position := boss.global_position
	await get_tree().physics_frame
	if boss.combat_state != AREA_RETREAT:
		_fail("Boss did not retreat before starting its area attack")
		return
	var away_direction := (area_start_position - player.global_position).normalized()
	if _any_area_sprite_visible(boss):
		_fail("Area effects appeared before the boss finished its retreat")
		return
	await get_tree().physics_frame
	if boss.velocity.dot(away_direction) <= 0.0:
		_fail("Boss did not fly away from the player before the area charge")
		return
	var retreat_frames := 0
	while boss.combat_state == AREA_RETREAT and retreat_frames < 90:
		await get_tree().physics_frame
		retreat_frames += 1
	if boss.combat_state != AREA_CHARGE:
		_fail("Boss did not begin its area charge after retreating")
		return
	var retreat_vector := boss.global_position - area_start_position
	if retreat_vector.dot(away_direction) < 70.0:
		_fail("Boss retreat distance changed from its previous half-coverage distance")
		return
	if not is_equal_approx(boss.state_timer, boss.area_charge_duration):
		_fail("Boss did not start its two-second area-attack charge after retreating")
		return

	boss.state_timer = 0.01
	await get_tree().physics_frame
	if boss.combat_state != AREA_WAVE or not _all_area_sprites_visible(boss):
		_fail("Combined old and new area effects did not launch together in all eight directions")
		return
	if boss.area_attack_damage != AREA_DAMAGE:
		_fail("Area attack damage is not configured to 40")
		return

	var area_sprites: Array = boss.area_sprites
	var expected_area_directions: Array[Vector2] = [
		Vector2(0.707107, 0.707107),
		Vector2(0.0, 1.0),
		Vector2(-0.707107, 0.707107),
		Vector2(-1.0, 0.0),
		Vector2(-0.707107, -0.707107),
		Vector2(0.0, -1.0),
		Vector2(0.707107, -0.707107),
		Vector2(1.0, 0.0)
	]
	for index in range(area_sprites.size()):
		var area_sprite := area_sprites[index] as Sprite2D
		if area_sprite.texture.resource_path.get_file() != "serangan_area_baru.png":
			_fail("Each direction should include the new area attack effect")
			return
		var aimed_direction := Vector2.LEFT.rotated(area_sprite.rotation)
		if aimed_direction.dot(expected_area_directions[index]) < 0.999:
			_fail("New area effect was not rotated to face its assigned direction")
			return
		var old_area_sprite := boss.old_area_sprites[index] as Sprite2D
		if old_area_sprite.texture.resource_path.get_file() != "serangan_area%d.png" % (index + 1):
			_fail("Each direction should retain its matching original area attack effect")
			return
		if not is_equal_approx(area_sprite.position.distance_to(old_area_sprite.position), 36.0):
			_fail("Original and new effects should retain a small visible gap")
			return
	await get_tree().create_timer(0.45).timeout
	if float(area_sprites[7].position.x) <= 0.0 or not is_zero_approx(float(area_sprites[7].position.y)):
		_fail("Eastbound area projectile did not follow its straight horizontal lane")
		return
	if not is_equal_approx(area_sprites[7].position.distance_to((boss.old_area_sprites[7] as Sprite2D).position), 36.0):
		_fail("Original and new eastbound effects did not keep their gap")
		return
	if float(area_sprites[0].position.x) <= 0.0 or float(area_sprites[0].position.y) <= 0.0:
		_fail("First diagonal projectile did not follow the supplied southeast lane")
		return
	if not is_equal_approx(float(area_sprites[0].position.x), float(area_sprites[0].position.y)):
		_fail("Diagonal projectile path was not a straight 45-degree lane")
		return
	if not is_zero_approx(float(area_sprites[5].position.x)) or player.damage_taken != AREA_DAMAGE:
		_fail("Area wave did not expand smoothly or deal exactly 40 damage when reached")
		return
	await get_tree().create_timer(0.6).timeout
	if boss.combat_state != FLYING or not boss.area_followup_melee or _any_area_sprite_visible(boss):
		_fail("Area effects did not disappear after reaching the configured boundary")
		return
	if not is_equal_approx(float(area_sprites[7].position.x), boss.area_attack_radius.x):
		_fail("Eastbound area effect did not reach the marked radius")
		return
	var position_before_melee_flight := boss.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame
	if boss.combat_state != FLYING or boss.velocity.dot(player.global_position - boss.global_position) <= 0.0:
		_fail("Boss did not fly back toward the player after its area attack")
		return
	if boss.global_position.distance_to(position_before_melee_flight) <= 0.0:
		_fail("Boss did not move toward the player after its area attack")
		return
	var melee_flight_frames := 0
	while boss.combat_state == FLYING and melee_flight_frames < 90:
		await get_tree().physics_frame
		melee_flight_frames += 1
	if boss.combat_state != boss.CombatState.HUNTING:
		_fail("Boss did not finish its return flight in melee range")
		return
	boss.area_attack_timer = boss.area_attack_interval

	player.damage_taken = 0
	player.global_position = boss.global_position + Vector2(110.0, 36.0)
	boss.area_attack_timer = 0.0
	await get_tree().physics_frame
	var second_retreat_frames := 0
	while boss.combat_state == AREA_RETREAT and second_retreat_frames < 90:
		await get_tree().physics_frame
		second_retreat_frames += 1
	if boss.combat_state != AREA_CHARGE:
		_fail("Boss did not enter the area charge after the next retreat")
		return
	boss.state_timer = 0.01
	await get_tree().physics_frame
	await get_tree().create_timer(1.1).timeout
	if player.damage_taken != 0:
		_fail("A player between the straight projectile lanes still took damage")
		return

	player.global_position = boss.global_position + Vector2(40.0, 0.0)
	boss.area_attack_timer = boss.area_attack_interval
	boss.attack_cooldown = 0.0
	boss.combat_state = AngelBossLevel5.CombatState.HUNTING
	var damage_before_melee := player.damage_taken
	await get_tree().physics_frame
	await get_tree().physics_frame
	if boss.combat_state != MELEE_FIRST or boss_sprite.texture.resource_path.get_file() != "serangan_1.png":
		_fail("Close-range combo did not start with the supplied first attack; state=%s texture=%s distance=%.1f cooldown=%.2f" % [
			boss.combat_state, boss_sprite.texture.resource_path.get_file(),
			boss.global_position.distance_to(player.global_position), boss.attack_cooldown
		])
		return
	if player.damage_taken != damage_before_melee + MELEE_DAMAGE:
		_fail("First close-range attack did not deal the configured contact damage")
		return
	var first_attack_size := boss_sprite.texture.get_size() * boss_sprite.scale

	await get_tree().create_timer(boss.melee_first_duration + 0.1).timeout
	var attack_visual: Sprite2D = boss.attack_visual
	if boss.combat_state != MELEE_SECOND or not attack_visual.visible or attack_visual.texture.resource_path.get_file() != "serangan_2.png":
		_fail("Second melee attack did not transition directly to the updated attack artwork")
		return
	if attack_visual.modulate.a <= 0.0 or boss.sprite.modulate.a >= 1.0:
		_fail("Second melee attack did not crossfade smoothly from the first attack")
		return
	var second_attack_size := attack_visual.texture.get_size() * attack_visual.scale
	if absf(first_attack_size.x - second_attack_size.x) > 1.0 or absf(first_attack_size.y - second_attack_size.y) > 1.0:
		_fail("Second melee attack artwork is not the same rendered size as the first attack")
		return
	if player.damage_taken != damage_before_melee + MELEE_DAMAGE * 2:
		_fail("Second close-range attack did not damage its target")
		return
	await get_tree().create_timer(boss.melee_second_duration + 0.1).timeout
	if boss.combat_state != AngelBossLevel5.CombatState.MELEE_RECOVERY or attack_visual.visible:
		_fail("Second attack did not fade back to the boss's normal pose")
		return

	print("Angel Boss Level 5 combat smoke test passed")
	level.queue_free()
	get_tree().quit()

func _any_area_sprite_visible(boss: AngelBossLevel5) -> bool:
	for effect in boss.area_sprites:
		if (effect as Sprite2D).visible:
			return true
	for effect in boss.old_area_sprites:
		if (effect as Sprite2D).visible:
			return true
	return false

func _all_area_sprites_visible(boss: AngelBossLevel5) -> bool:
	var effects: Array = boss.area_sprites
	var old_effects: Array = boss.old_area_sprites
	if effects.size() != 8 or old_effects.size() != 8:
		return false
	for index in range(effects.size()):
		if not (effects[index] as Sprite2D).visible or not (old_effects[index] as Sprite2D).visible:
			return false
	return true

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
