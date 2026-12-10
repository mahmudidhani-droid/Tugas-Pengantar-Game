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
		var inventory_ui := level.get_node("HUD/HUDControls/InventoryUI") as CanvasLayer
		var inventory_button := inventory_ui.get_node("OpenButton") as Button
		var pause_button := level.get_node("PauseMenu/PauseButton") as TextureButton
		var timer_artwork := timer_hud.get_node("TimerArtwork") as TextureRect
		var timer_label := timer_hud.get_node("ElapsedTime") as Label
		var coin_rect := coin_hud.get_global_rect()
		var inventory_rect := inventory_button.get_global_rect()
		var timer_rect := timer_hud.get_global_rect()
		var pause_rect := pause_button.get_global_rect()
		var timer_label_rect := timer_label.get_global_rect()
		var timer_atlas := timer_artwork.texture as AtlasTexture
		var pause_atlas := pause_button.texture_normal as AtlasTexture
		if coin_rect.intersects(timer_rect):
			push_error("Coin and timer HUD overlap in " + scene_path)
			get_tree().quit(1)
			return
		if inventory_ui == null or inventory_ui.get_node_or_null("OpenButton") == null:
			push_error("Inventory button should be present in the editable HUD scene: " + scene_path)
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
		var pause_center_x := pause_rect.position.x + pause_rect.size.x / 2.0
		var inventory_center_x := inventory_rect.position.x + inventory_rect.size.x / 2.0
		var timer_text_center_x := timer_label_rect.position.x + timer_label_rect.size.x / 2.0 - timer_rect.position.x
		var timer_text_center_y := timer_label_rect.position.y + timer_label_rect.size.y / 2.0 - timer_rect.position.y
		if not is_equal_approx(timer_text_center_x, 74.0) or not is_equal_approx(timer_text_center_y, 17.5) or not is_equal_approx(timer_rect.position.x - coin_rect.end.x, 8.0) or not is_equal_approx(pause_rect.position.x - timer_rect.end.x, 8.0) or not is_equal_approx(pause_center_x, inventory_center_x) or not is_equal_approx(pause_rect.size.x, 34.0) or not is_equal_approx(pause_rect.size.y, 35.0):
			push_error("Timer and visible Pause button are not aligned in " + scene_path)
			get_tree().quit(1)
			return

		level.queue_free()
		await get_tree().process_frame

	print("Timer, coin, and pause HUD layout smoke test passed")
	get_tree().quit(0)
