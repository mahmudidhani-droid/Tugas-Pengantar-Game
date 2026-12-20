extends Node

const LEVEL_SCENES := [
	"res://scenes/level_01.tscn",
	"res://scenes/level_02.tscn",
	"res://scenes/level_03.tscn",
	"res://scenes/level_04.tscn",
	"res://scenes/level_05.tscn",
	"res://scenes/level_boss.tscn",
	"res://scenes/level_boss_02.tscn",
	"res://scenes/level_boss_03.tscn",
	"res://scenes/level_boss_04.tscn",
	"res://scenes/level_boss_05.tscn"
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	for scene_path in LEVEL_SCENES:
		var level := (load(scene_path) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		await get_tree().process_frame

		var timer_hud := level.get_node("HUD/HUDControls/TimerHUD") as Control
		var coin_hud := level.get_node("HUD/HUDControls/CoinHUD") as Control
		var inventory_button := level.get_node_or_null("HUD/HUDControls/InventoryUI/OpenButton") as Button
		if inventory_button == null:
			push_error("Inventory button is missing in " + scene_path)
			get_tree().quit(1)
			return
		var pause_button := level.get_node("PauseMenu/PauseButton") as TextureButton
		var timer_artwork := timer_hud.get_node("TimerArtwork") as TextureRect
		var timer_label := timer_hud.get_node("ElapsedTime") as Label
		var coin_rect := _viewport_rect(coin_hud)
		var inventory_rect := _viewport_rect(inventory_button)
		var timer_rect := _viewport_rect(timer_hud)
		var pause_rect := _viewport_rect(pause_button)
		var timer_label_rect := _viewport_rect(timer_label)
		var timer_atlas := timer_artwork.texture as AtlasTexture
		var pause_atlas := pause_button.texture_normal as AtlasTexture
		if coin_rect.intersects(timer_rect):
			push_error("Coin and timer HUD overlap in " + scene_path)
			get_tree().quit(1)
			return
		if timer_atlas == null or pause_atlas == null:
			push_error("Timer and Pause artwork should use separate atlas regions")
			get_tree().quit(1)
			return
		if timer_atlas.atlas.resource_path != "res://assets/timer_hud_strip.png" or timer_atlas.region != Rect2(0.0, 0.0, 650.0, 195.0):
			push_error("Timer artwork should only show the timer region")
			get_tree().quit(1)
			return
		if pause_atlas.atlas.resource_path != "res://assets/timer_hud_strip.png" or pause_atlas.region != Rect2(650.0, 0.0, 185.0, 195.0):
			push_error("Pause button should show the pause region from the timer strip")
			get_tree().quit(1)
			return
		var timer_text_center := timer_label_rect.get_center() - timer_rect.position
		if not timer_text_center.is_equal_approx(Vector2(74.0, 17.5)):
			push_error("Timer text is off center in " + scene_path)
			get_tree().quit(1)
			return
		var coin_timer_gap := timer_rect.position.x - coin_rect.end.x
		var timer_pause_gap := pause_rect.position.x - timer_rect.end.x
		if not is_equal_approx(coin_timer_gap, 8.0) or not is_equal_approx(timer_pause_gap, 8.0):
			push_error("Coin, Timer, and Pause spacing is uneven in " + scene_path)
			get_tree().quit(1)
			return
		if not is_equal_approx(pause_rect.position.y, timer_rect.position.y) or not pause_rect.size.is_equal_approx(Vector2(34.0, 35.0)):
			push_error("Pause button position or size does not match the timer row in " + scene_path)
			get_tree().quit(1)
			return
		var inventory_gap := inventory_rect.position.y - pause_rect.end.y
		if not is_equal_approx(pause_rect.get_center().x, inventory_rect.get_center().x) or inventory_gap < 4.0:
			push_error("Inventory button %s needs at least 4 px below Pause %s in %s" % [inventory_rect, pause_rect, scene_path])
			get_tree().quit(1)
			return
		if not get_viewport().get_visible_rect().encloses(inventory_rect):
			push_error("Inventory button is clipped by the viewport in " + scene_path)
			get_tree().quit(1)
			return

		level.queue_free()
		await get_tree().process_frame

	print("Timer, coin, and pause HUD layout smoke test passed")
	get_tree().quit(0)

func _viewport_rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
