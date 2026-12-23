extends "res://tests/equipped_weapon_level_smoke.gd"

const EFFECT_FILES := {
	"weapon_iron": "iron_sword_efek.png",
	"weapon_flame": "flame_sword_efek.png",
	"weapon_frost": "frost_sword_efek.png",
	"weapon_thunder": "thunder_sword_efek.png",
	"weapon_holy": "holy_sword_efek.png",
	"loot_algorithm_sword": "algorithm_sword_efek.png",
	"loot_xor_staff": "xor_staff_efek.png",
	"loot_and_spear": "and_spear_efek.png",
	"loot_nor_sword": "nor_sword_efek.png"
}

var _inventory: CanvasLayer
var _swap_checks := 0

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var boss_id := "level_boss_05" if args.is_empty() else args[0]
	var save_manager := root.get_node("SaveManager")
	var weapon_ids := _prepare_weapon_fixture(save_manager)
	if change_scene_to_file("res://scenes/%s.tscn" % boss_id) != OK:
		push_error("Could not load " + boss_id)
		quit(1)
		return
	await scene_changed
	player = current_scene.get_node("Player")
	_inventory = current_scene.get_node("HUD/HUDControls/InventoryUI")
	player.attack_sfx.stream = null
	spawn = player.global_position
	await _step(2)

	for skin_id in ITEMS.CHARACTER_ITEMS:
		if not save_manager.equip_shop_skin(skin_id) or not save_manager.equip_shop_weapon(weapon_ids.back()):
			_failed("Could not prepare %s in %s" % [skin_id, boss_id])
			break
		var old_weapon_id := String(weapon_ids.back())
		for flying in [false, true]:
			for new_weapon_id in weapon_ids:
				if not await _swap_during_attack(old_weapon_id, new_weapon_id, flying):
					break
				old_weapon_id = new_weapon_id
			if not _failures.is_empty():
				break
		if not _failures.is_empty():
			break

	_move(Vector2.ZERO)
	paused = false
	DirAccess.remove_absolute(save_manager.save_path_override)
	for failure in _failures:
		print("BOSS_SWAP_FAIL ", boss_id, " ", failure)
	print("BOSS_SWAP_CHECKS ", boss_id, " ", _swap_checks, " swaps; ", _checks,
		" attachment samples; max_gap_px=", _largest_gap, " failures=", _failures.size())
	quit(0 if _failures.is_empty() and _swap_checks == ITEMS.CHARACTER_ITEMS.size() * weapon_ids.size() * 2 else 1)

func _swap_during_attack(old_weapon_id: String, new_weapon_id: String, flying: bool) -> bool:
	var context := "%s / %s → %s / %s" % [player.active_skin_id, old_weapon_id, new_weapon_id, "flight" if flying else "walk"]
	var new_name: String = ITEMS.get_weapon(new_weapon_id)["name"]
	var visual = player.attack_visual
	_move(Vector2.ZERO)
	await _step(2)
	player.current_hp = player.max_hp
	player.global_position = spawn
	player.reset_physics_interpolation()
	var direction := _takeoff_direction() if flying else Vector2.RIGHT
	_move(direction)
	await _step(36 if flying else 3)
	if _is_flying() != flying:
		_failed(context + " did not enter the expected locomotion frame")
		return false
	_send_attack(true)
	_send_attack(false)
	await _step(1)
	if not _check_effect(old_weapon_id, context + " before opening inventory"):
		return false
	var old_tween := player.attack_animation
	var old_impact: Node2D = visual._impact

	_press_inventory()
	await process_frame
	if not paused or not _inventory.overlay.visible or not old_tween.is_valid():
		_failed(context + " did not open the live inventory while an attack was active")
		return false
	var new_button := _weapon_button(new_name)
	if new_button == null or new_button.text != "Pasang":
		_failed(context + " missing the equip button in the live inventory")
		return false
	if not await _scroll_to(new_button):
		_failed(context + " could not scroll to the selected weapon")
		return false
	await _click(new_button)

	var equipped_button := _weapon_button(new_name)
	if player.equipped_weapon != new_name or equipped_button == null or equipped_button.text != "Lepas":
		_failed(context + " did not equip the selected weapon through the UI")
		return false
	if not paused or player.is_attacking or old_tween.is_valid() or visual.effect.visible or visual._impact != null:
		_failed(context + " left the previous attack active after equipping")
		return false
	if is_instance_valid(old_impact) and old_impact.is_visible_in_tree():
		_failed(context + " left the previous impact visible")
		return false
	_check_frame(context + " with inventory open", new_weapon_id, player.facing_direction)

	_press_inventory()
	if paused or _inventory.overlay.visible:
		_failed(context + " did not resume combat when closing the inventory")
		return false
	_check_frame(context + " before the first attack", new_weapon_id, player.facing_direction)
	_send_attack(true)
	_send_attack(false)
	if not _check_effect(new_weapon_id, context + " on the first attack after closing inventory"):
		return false
	var turned_direction := -direction
	_move(turned_direction)
	await _step(1)
	_check_frame(context + " after turning", new_weapon_id, turned_direction)
	if player.facing_direction != turned_direction or not _check_effect(new_weapon_id, context + " after turning"):
		_failed(context + " could not turn with the newly equipped weapon")
		return false

	_move(Vector2.ZERO)
	await player.attack_animation.finished
	_swap_checks += 1
	return _failures.is_empty()

func _check_effect(weapon_id: String, context: String) -> bool:
	var visual = player.attack_visual
	var effect: Sprite2D = visual.effect
	var impact: Node2D = visual._impact
	var flash := impact.get_node_or_null("ElementalImpactFlash") as Sprite2D if impact else null
	if (not player.is_attacking or not effect.is_visible_in_tree()
			or effect.texture == null or effect.texture.resource_path.get_file() != EFFECT_FILES[weapon_id]
			or flash == null or not flash.is_visible_in_tree() or flash.texture != effect.texture):
		_failed(context + " showed the wrong attack or impact effect")
		return false
	return true

func _weapon_button(weapon_name: String) -> Button:
	for button in _inventory.item_list.find_children("*", "Button", true, false):
		if button.get_meta("inventory_item", "") == weapon_name:
			return button
	return null

func _press_inventory() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = &"inventory"
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func _scroll_to(button: Button) -> bool:
	var scroll: ScrollContainer = _inventory.scroll
	var viewport := scroll.get_global_rect().grow(-4.0)
	for step in range(16):
		await process_frame
		var target := button.get_global_rect().get_center()
		if viewport.has_point(target):
			return true
		var wheel := InputEventMouseButton.new()
		wheel.position = viewport.get_center()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN if target.y > viewport.end.y else MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		wheel.factor = 4.0
		root.push_input(wheel, true)
		var wheel_release := wheel.duplicate() as InputEventMouseButton
		wheel_release.pressed = false
		root.push_input(wheel_release, true)
	return false

func _click(button: Button) -> void:
	await process_frame
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
