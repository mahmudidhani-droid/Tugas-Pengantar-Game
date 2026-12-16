extends CanvasLayer
class_name GameOverUI

static var is_victory: bool = true
static var current_level_path: String = "res://scenes/level_boss.tscn"
static var next_level_path: String = "res://scenes/level_02.tscn"
static var completed_time_seconds: int = 0
static var reward_coins: int = 0
static var crystal_reward_coins: int = 0

var lanjut_btn: Button = null
var retry_btn: Button
var menu_btn: Button

static func trigger_victory(tree: SceneTree, from_scene_path: String = "") -> void:
	if from_scene_path.is_empty() and tree.current_scene:
		from_scene_path = tree.current_scene.scene_file_path
	if from_scene_path.is_empty():
		return
	var game_timer := tree.root.get_node("GameTimer")
	game_timer.finish_run()
	if not game_timer.claim_completion_reward():
		return

	is_victory = true
	current_level_path = from_scene_path
	completed_time_seconds = game_timer.get_elapsed_seconds()
	var save_manager := tree.root.get_node("SaveManager")
	reward_coins = save_manager.complete_level_for_scene(current_level_path, game_timer.get_completion_reward_coins())
	crystal_reward_coins = save_manager.get_crystal_reward_this_run()
	next_level_path = save_manager.get_next_scene_after_completion(current_level_path)
	tree.paused = false
	tree.call_deferred("change_scene_to_file", "res://scenes/game_over_ui.tscn")

static func trigger_game_over(tree: SceneTree, from_scene_path: String = "") -> void:
	is_victory = false
	tree.root.get_node("GameTimer").stop_run()
	if from_scene_path != "":
		current_level_path = from_scene_path
	next_level_path = current_level_path
	tree.paused = false
	tree.call_deferred("change_scene_to_file", "res://scenes/game_over_ui.tscn")

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var victory_sprite := get_node_or_null("Victory") as Sprite2D
	if victory_sprite:
		victory_sprite.visible = is_victory
		if is_victory:
			victory_sprite.texture = load("res://assets/shop_inventory_hero_pack/victory_2_clean.png")
			victory_sprite.centered = true
			victory_sprite.position = vp_size * 0.5
			if victory_sprite.texture:
				var tex_size: Vector2 = victory_sprite.texture.get_size()
				if tex_size.x > 0.0 and tex_size.y > 0.0:
					victory_sprite.scale = Vector2(vp_size.x / tex_size.x, vp_size.y / tex_size.y)
	if is_victory:
		_build_victory_summary()
		lanjut_btn = $BtnLanjut
		menu_btn = $BtnMenuUtama
		lanjut_btn.grab_focus()
	else:
		_build_game_over_screen()

func _build_game_over_screen() -> void:
	for child in get_children():
		if child is BaseButton:
			child.visible = false

	var background := TextureRect.new()
	background.name = "GameOverBackground"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = load("res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/13_Main_Menu_and_UI_Screens/617tampilan_game_over.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)

	retry_btn = _create_transparent_button("RetryLevelButton", Vector2(211.0, 236.0), Vector2(220.0, 40.0))
	retry_btn.pressed.connect(_on_retry_pressed)
	add_child(retry_btn)

	menu_btn = _create_transparent_button("ReturnToMenuButton", Vector2(214.0, 275.0), Vector2(215.0, 38.0))
	menu_btn.pressed.connect(_on_return_to_menu_pressed)
	add_child(menu_btn)
	retry_btn.grab_focus()

func _build_victory_summary() -> void:
	var base_reward := mini(reward_coins, get_tree().root.get_node("GameTimer").MIN_COMPLETION_REWARD_COINS)
	var speed_bonus := maxi(0, reward_coins - base_reward)
	var coin_text := "+%d" % base_reward
	var potion_text := "+0"
	var crystal_text := "+%d" % crystal_reward_coins

	_add_summary_value("CoinRewardValue", coin_text, Vector2(0.357, 0.555), 48.0, 11)
	_add_summary_value("PotionRewardValue", potion_text, Vector2(0.500, 0.555), 48.0, 11)
	_add_summary_value("CrystalRewardValue", crystal_text, Vector2(0.643, 0.555), 58.0, 11)
	_add_summary_value("CompletionTimeValue", get_tree().root.get_node("GameTimer").format_time(completed_time_seconds), Vector2(0.418, 0.732), 66.0, 12)
	_add_summary_value("CompletionBonusValue", "+%d Koin" % speed_bonus, Vector2(0.627, 0.732), 104.0, 11)

func _add_summary_value(label_name: String, label_text: String, anchor: Vector2, width: float, font_size: int) -> void:
	var label := Label.new()
	label.name = label_name
	label.text = label_text
	label.anchor_left = anchor.x
	label.anchor_top = anchor.y
	label.anchor_right = anchor.x
	label.anchor_bottom = anchor.y
	label.offset_left = -width * 0.5
	label.offset_top = -8.0
	label.offset_right = width * 0.5
	label.offset_bottom = 8.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0) if "Time" not in label_name else Color(1.0, 1.0, 1.0, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.16, 1.0))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

func _create_transparent_button(button_name: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.name = button_name
	button.position = button_position
	button.size = button_size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.flat = true
	return button

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event and key_event.pressed and not key_event.echo:
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_SPACE:
			if is_victory:
				_on_lanjut_pressed()
			else:
				_on_retry_pressed()
		elif key_event.keycode == KEY_ESCAPE:
			_on_return_to_menu_pressed()

func _on_lanjut_pressed() -> void:
	get_tree().paused = false
	var target: String = next_level_path if is_victory else current_level_path
	if ResourceLoader.exists(target):
		if is_victory:
			get_tree().root.get_node("GameTimer").restart_for_scene(target)
		get_tree().change_scene_to_file(target)
	else:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_keluar_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()

func _on_retry_pressed() -> void:
	get_tree().paused = false
	Player.restore_level_start_progress(current_level_path)
	if ResourceLoader.exists(current_level_path):
		get_tree().root.get_node("GameTimer").restart_for_scene(current_level_path)
		get_tree().change_scene_to_file(current_level_path)
	else:
		push_error("Scene untuk mengulang level tidak ditemukan: " + current_level_path)

func _on_return_to_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
