extends SceneTree

const LEVEL := "res://scenes/level_01.tscn"
const DIRECTIONS := {
	"move_up": Vector2.UP,
	"move_down": Vector2.DOWN,
	"move_left": Vector2.LEFT,
	"move_right": Vector2.RIGHT
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := root.get_node("SaveManager")
	save_manager.save_path_override = "user://mobile_controls_smoke_%d.json" % OS.get_process_id()
	save_manager.load_progress()
	if change_scene_to_file(LEVEL) != OK:
		_fail("Could not load Level 1")
		return
	await scene_changed
	var hud := current_scene.get_node("HUD")
	if not hud.has_node("HUDControls/MobileControls"):
		hud._add_mobile_controls()
	var controls := hud.get_node("HUDControls/MobileControls") as Node2D
	var player := current_scene.get_node("Player") as Player
	player.attack_sfx.stream = null
	var up := _touch_origin(controls, "move_up")
	var down := _touch_origin(controls, "move_down")
	var left := _touch_origin(controls, "move_left")
	var right := _touch_origin(controls, "move_right")
	var viewport := controls.get_viewport_rect()
	if not (up.x == down.x and up.y < down.y and left.y == down.y and right.y == down.y
			and left.x < down.x and right.x > down.x and right.x < viewport.get_center().x
			and up.y > viewport.get_center().y):
		_fail("Expected an up arrow above the left, down, right row")
		return

	for action in DIRECTIONS:
		var position_before := player.global_position
		var point := _touch_origin(controls, action)
		_touch(0, point, true)
		await physics_frame
		await physics_frame
		var direction: Vector2 = DIRECTIONS[action]
		if not Input.is_action_pressed(action) or (player.global_position - position_before).dot(direction) <= 0.0:
			_fail("Touch did not move the player: " + action)
			return
		_touch(0, point, false)
		if Input.is_action_pressed(action):
			_fail("Movement remained pressed after lifting the finger: " + action)
			return

	_touch(0, left, true)
	_drag(0, down)
	if Input.is_action_pressed("move_left") or not Input.is_action_pressed("move_down"):
		_fail("Sliding a held finger did not switch direction")
		return
	var attack := _touch_origin(controls, "attack")
	_touch(1, attack, true)
	await process_frame
	if not Input.is_action_pressed("move_down") or not player.is_attacking:
		_fail("Could not attack with a second finger while moving")
		return
	_touch(1, attack, false)
	paused = true
	await process_frame
	if controls.visible or Input.is_action_pressed("move_down"):
		_fail("Pausing did not hide controls and release movement")
		return
	paused = false
	_touch(0, down, false)
	await process_frame

	var interact := controls.get_node("interact") as TouchScreenButton
	var label := interact.get_child(0).get_child(0) as Label
	var logic_switch := current_scene.get_node("SwitchA") as LogicSwitch
	player.global_position = logic_switch.global_position + Vector2(0, 24)
	await physics_frame
	await physics_frame
	var interact_point := _touch_origin(controls, "interact")
	if not (viewport.get_center().x < interact_point.x and interact_point.x < attack.x):
		_fail("The E button should be beside the attack button")
		return
	_touch(0, interact_point, true)
	await process_frame
	_touch(0, interact_point, false)
	if label.text != "E" or not logic_switch.is_active:
		_fail("Tapping the E button did not activate Saklar A")
		return
	print("MOBILE_CONTROLS_SMOKE_OK")
	quit(0)

func _touch_origin(controls: Node2D, action: String) -> Vector2:
	var button := controls.get_node(action) as TouchScreenButton
	return button.get_global_transform_with_canvas().origin

func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = point
	touch.pressed = pressed
	root.push_input(touch, true)
	Input.flush_buffered_events()

func _drag(index: int, point: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = point
	root.push_input(drag, true)
	Input.flush_buffered_events()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
