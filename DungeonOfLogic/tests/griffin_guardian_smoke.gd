extends Node

const LEVEL_SCENE: PackedScene = preload("res://scenes/level_05.tscn")
const GUARDIAN_SCENE: PackedScene = preload("res://scenes/griffin_guardian.tscn")

class TrainingPlayer:
	extends Node2D

	var damage_received: int = 0

	func take_damage(amount: int) -> void:
		damage_received += amount

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := LEVEL_SCENE.instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var guardians := level.get_node("GriffinGuardians")
	var expected_positions := {
		"Northwest": Vector2(151, 70),
		"Northeast": Vector2(493, 70),
		"Southwest": Vector2(166, 159),
		"EastMiddle": Vector2(503, 136)
	}
	if guardians.get_child_count() != expected_positions.size():
		_fail("Sky Sanctuary should contain four Griffin guardians")
		return
	for guardian_name in expected_positions:
		var placed_guardian := guardians.get_node(guardian_name) as GriffinGuardian
		if placed_guardian.position != expected_positions[guardian_name]:
			_fail("Griffin %s is not at its marked map position" % guardian_name)
			return
		if _guardian_overlaps_map(placed_guardian.global_position):
			_fail("Griffin %s is placed on a blocked map obstacle" % guardian_name)
			return
		if placed_guardian.max_hp != 200 or placed_guardian.current_hp != 200 or placed_guardian.damage_per_hit != 15:
			_fail("Griffin %s does not have 200 HP and 15 damage per hit" % guardian_name)
			return
		if placed_guardian.state != GriffinGuardian.GuardianState.IDLE:
			_fail("Griffin %s should wait in place until the player enters its area" % guardian_name)
			return
		if placed_guardian.sprite.texture.resource_path.get_file() != "grifin1.png":
			_fail("Griffin %s is not using the provided idle sprites" % guardian_name)
			return
		var label := placed_guardian.status_label
		if label.get_theme_font_size("font_size") != 6 or label.offset_top != -33.0 or label.offset_bottom != -17.0:
			_fail("Griffin %s name and HP label should match other monsters and sit above its head" % guardian_name)
			return
		var notice_shape := placed_guardian.detection_shape.shape as CircleShape2D
		if notice_shape == null or not is_equal_approx(notice_shape.radius, 40.0):
			_fail("Griffin %s does not use its marked activation radius" % guardian_name)
			return

	var guardian := GUARDIAN_SCENE.instantiate() as GriffinGuardian
	guardian.global_position = Vector2(100, 100)
	get_tree().root.add_child(guardian)
	var training_player := TrainingPlayer.new()
	training_player.add_to_group("player")
	training_player.global_position = guardian.global_position + Vector2(80, 0)
	get_tree().root.add_child(training_player)
	await get_tree().physics_frame
	guardian.set_physics_process(false)

	var home_position := guardian.global_position
	guardian._physics_process(1.0 / 60.0)
	if guardian.global_position != home_position or guardian.state != GriffinGuardian.GuardianState.IDLE:
		_fail("Griffin moved before the player entered its activation area")
		return

	training_player.global_position = home_position + Vector2(34, 0)
	guardian._on_activation_area_body_entered(training_player)
	guardian._physics_process(0.1)
	if guardian.state != GriffinGuardian.GuardianState.CHASE or guardian.global_position == home_position:
		_fail("Griffin did not move toward the player inside its area")
		return

	training_player.global_position = home_position + Vector2(18, 0)
	guardian.global_position = home_position
	guardian._physics_process(1.0 / 60.0)
	if guardian.state != GriffinGuardian.GuardianState.ATTACK or guardian.current_attack_step != GriffinGuardian.AttackStep.JUMP:
		_fail("Griffin's first attack should be a jump")
		return
	if guardian.sprite.texture.resource_path.get_file() != "serangan_grifin1.png":
		_fail("Griffin's first attack is not using the supplied jump sprite")
		return
	guardian._physics_process(0.2)
	if guardian.sprite.position.y >= guardian.default_sprite_position.y:
		_fail("Griffin's first attack should visibly jump")
		return
	guardian._physics_process(guardian.attack_duration)
	if training_player.damage_received != 0:
		_fail("Griffin's first jump attack should not deal damage")
		return

	guardian._physics_process(guardian.attack_cooldown_duration + 0.01)
	if guardian.state != GriffinGuardian.GuardianState.ATTACK or guardian.current_attack_step != GriffinGuardian.AttackStep.SLASH:
		_fail("Griffin's second attack should be the damaging slash")
		return
	if guardian.sprite.texture.resource_path.get_file() != "serangan_grifin2.png":
		_fail("Griffin's second attack is not using the supplied slash sprite")
		return
	guardian._physics_process(guardian.attack_duration * 0.6)
	if training_player.damage_received != 15:
		_fail("Griffin's second attack should deal exactly 15 damage")
		return

	training_player.global_position = home_position + Vector2(55, 0)
	guardian._on_activation_area_body_exited(training_player)
	guardian.global_position = home_position + Vector2(14, 0)
	var distance_before_return := guardian.global_position.distance_to(home_position)
	guardian._physics_process(0.1)
	if guardian.state != GriffinGuardian.GuardianState.RETURN or guardian.global_position.distance_to(home_position) >= distance_before_return:
		_fail("Griffin should return home as soon as the player leaves its area")
		return
	guardian.set_physics_process(true)
	await get_tree().create_timer(0.7).timeout
	if guardian.state != GriffinGuardian.GuardianState.IDLE or not guardian.global_position.is_equal_approx(home_position):
		_fail("Griffin did not return to its original position")
		return

	guardian.take_damage(guardian.current_hp)
	if not guardian.is_defeated or guardian.current_hp != 0 or not guardian.is_queued_for_deletion():
		_fail("Griffin should be removed immediately when its HP reaches zero")
		return
	if guardian.is_visible_in_tree() or not guardian.status_label.text.is_empty() or guardian.status_label.text.contains("KALAH"):
		_fail("A defeated Griffin should disappear without showing a defeat label")
		return

	level.queue_free()
	training_player.queue_free()
	await get_tree().process_frame
	print("GRIFFIN_GUARDIAN_SMOKE_OK")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

func _guardian_overlaps_map(position: Vector2) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, position)
	query.collision_mask = 1
	query.collide_with_bodies = true
	for result in get_viewport().world_2d.direct_space_state.intersect_shape(query, 8):
		if result.get("collider") is StaticBody2D and String(result["collider"].name) == "MapBlockers":
			return true
	return false
