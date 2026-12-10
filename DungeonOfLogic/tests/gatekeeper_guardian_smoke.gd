extends SceneTree

class TestPlayer:
	extends CharacterBody2D

	var damage_taken: int = 0

	func _ready() -> void:
		add_to_group("player")

	func take_damage(amount: int) -> void:
		damage_taken += amount

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := (load("res://scenes/level_05.tscn") as PackedScene).instantiate()
	var placed_guardian := level.get_node_or_null("GatekeeperGuardian") as CharacterBody2D
	if placed_guardian == null or placed_guardian.position != Vector2(320, 66):
		_fail("The editable Gatekeeper scene should be placed in Level 5")
		return
	level.free()

	var guardian := (load("res://scenes/gatekeeper_guardian.tscn") as PackedScene).instantiate() as CharacterBody2D
	guardian.position = Vector2(320, 66)
	root.add_child(guardian)
	await physics_frame

	if guardian.max_hp != 350 or guardian.contact_damage != 25:
		_fail("Gatekeeper should have 350 HP and deal 25 damage per hit")
		return
	if guardian.get("movement_frames").size() != 3 or guardian.get("attack_frames").size() != 3:
		_fail("Gatekeeper animation frames should be editable in the Inspector")
		return
	if guardian.get("guardian_state") != 0:
		_fail("Gatekeeper should wait before the player enters its area")
		return

	var home_position := guardian.global_position
	var player := TestPlayer.new()
	player.collision_layer = 2
	player.collision_mask = 0
	var player_shape := CollisionShape2D.new()
	var player_circle := CircleShape2D.new()
	player_circle.radius = 8.0
	player_shape.shape = player_circle
	player.add_child(player_shape)
	player.position = home_position + Vector2(0, 80)
	root.add_child(player)
	await physics_frame
	if guardian.is_activated:
		_fail("Gatekeeper should remain idle outside its detection area")
		return

	player.global_position = home_position + Vector2(72, 0)
	for _frame in range(3):
		await physics_frame
	if guardian.get("guardian_state") != 1:
		_fail("Gatekeeper should approach a player inside its area")
		return

	player.global_position = home_position + Vector2(20, 0)
	for _frame in range(55):
		await physics_frame
	if player.damage_taken < 50:
		_fail("Continuous attacks should deal damage on successive animation loops")
		return
	if guardian.get("guardian_state") != 2:
		_fail("Attack animation should loop without leaving the attacking state")
		return
	var attack_frames: Array = guardian.get("attack_frames")
	if not attack_frames.has(guardian.get_node("Sprite2D").texture):
		_fail("The repeating attack animation should display its supplied effect frames")
		return

	player.global_position = home_position + Vector2(180, 0)
	for _frame in range(90):
		await physics_frame
	if guardian.global_position.distance_to(home_position) > 2.0:
		_fail("Gatekeeper should return home when the player leaves its area")
		return
	if guardian.get("guardian_state") != 0:
		_fail("Gatekeeper should wait again after returning home")
		return
	if guardian.status_label.get_theme_font_size("font_size") != 6:
		_fail("Gatekeeper HP label should use the lightweight 6px font")
		return

	guardian.call("take_damage", guardian.get("current_hp"))
	await process_frame
	if is_instance_valid(guardian):
		_fail("Gatekeeper should disappear immediately when its HP reaches zero")
		return

	print("Gatekeeper guardian smoke test passed")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
