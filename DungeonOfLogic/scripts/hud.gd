extends CanvasLayer
class_name GameHUD

const QUIZ_PANEL_ART: Texture2D = preload("res://assets/maps/Crystal Crown Quiz Panel.png")
const MOBILE_CONTROLS := preload("res://scripts/mobile_controls.gd")
const QUIZ_PANEL_SIZE := Vector2(768.0, 512.0)
const QUIZ_TITLE_FONT_SIZE := 21
const ANSWER_LETTERS: Array[String] = ["A", "B", "C", "D"]

@onready var health_material: ShaderMaterial = $TopPanel/Artwork.material as ShaderMaterial
@onready var health_label: Label = $TopPanel/Artwork/Health
@onready var attack_label: Label = $TopPanel/Artwork/Attack
@onready var defense_label: Label = $TopPanel/Artwork/Defense
@onready var dialog_panel: Panel = $DialogPanel
@onready var dialog_text: Label = $DialogPanel/DialogLabel
@onready var timer_label: Label = $HUDControls/TimerHUD/ElapsedTime
@onready var coin_label: Label = $HUDControls/CoinHUD/CoinBalance
@onready var inventory_ui: CanvasLayer = $HUDControls/InventoryUI

var message_sequence: int = 0
var quiz_canvas: CanvasLayer
var quiz_overlay: Control
var quiz_title: Label
var quiz_question: Label
var quiz_timer_label: Label
var quiz_time_bar: ProgressBar
var quiz_timer: Timer
var quiz_cancel_button: Button
var quiz_answer_buttons: Array[Button] = []
var active_switch: LogicSwitch
var active_question: Dictionary = {}
var active_player: Player
var quiz_resolving: bool = false

func _ready() -> void:
	_build_quiz_ui()
	if get_tree().current_scene:
		GameTimer.begin_for_scene(get_tree().current_scene.scene_file_path)
	GameTimer.time_updated.connect(_on_game_time_updated)
	_on_game_time_updated(GameTimer.get_elapsed_seconds())

	active_player = get_tree().get_first_node_in_group("player") as Player
	if active_player:
		active_player.stats_changed.connect(_on_player_stats_changed)
		active_player.show_message.connect(_on_show_message)
		active_player.emit_stats()
		inventory_ui.set("player", active_player)
		if DisplayServer.is_touchscreen_available():
			_add_mobile_controls()

	for node in get_tree().get_nodes_in_group("logic_switch"):
		var logic_switch := node as LogicSwitch
		if logic_switch and not logic_switch.quiz_requested.is_connected(_on_switch_quiz_requested):
			logic_switch.quiz_requested.connect(_on_switch_quiz_requested)

func _add_mobile_controls() -> void:
	var controls := MOBILE_CONTROLS.new()
	controls.name = "MobileControls"
	controls.player = active_player
	$HUDControls.add_child(controls)

	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialog_panel.offset_left = -150.0
	dialog_panel.offset_right = 150.0
	dialog_panel.offset_top = -65.0
	dialog_panel.offset_bottom = -14.0
	dialog_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog_text.offset_left = 9.0
	dialog_text.offset_right = -9.0
	dialog_text.offset_top = 5.0
	dialog_text.offset_bottom = -5.0
	quiz_cancel_button.text = "TUTUP"

func _on_game_time_updated(elapsed_seconds: int) -> void:
	if timer_label:
		timer_label.text = GameTimer.format_time(elapsed_seconds)
	_update_coin_hud()

func _process(_delta: float) -> void:
	if quiz_overlay and quiz_overlay.visible and quiz_timer and quiz_timer.is_stopped() == false:
		_update_quiz_timer_display()
	_update_coin_hud()

func _update_coin_hud() -> void:
	if not coin_label or not is_inside_tree():
		return
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var balance := str(save_manager.total_coins)
		if balance != coin_label.text:
			coin_label.text = balance
			coin_label.add_theme_font_size_override("font_size", clampi(floori(53.0 / balance.length()), 6, 14))

func _input(event: InputEvent) -> void:
	if not quiz_overlay or not quiz_overlay.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
		_cancel_quiz()
		get_viewport().set_input_as_handled()

func _build_quiz_ui() -> void:
	quiz_canvas = CanvasLayer.new()
	quiz_canvas.name = "QuizCanvas"
	quiz_canvas.layer = 40
	quiz_canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(quiz_canvas)

	quiz_overlay = Control.new()
	quiz_overlay.name = "QuizOverlay"
	quiz_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quiz_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	quiz_overlay.visible = false
	quiz_canvas.add_child(quiz_overlay)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.014, 0.035, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	quiz_overlay.add_child(dim)

	var panel := TextureRect.new()
	panel.name = "QuizPanel"
	panel.texture = QUIZ_PANEL_ART
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = QUIZ_PANEL_SIZE
	quiz_overlay.add_child(panel)
	quiz_overlay.resized.connect(_fit_quiz_panel.bind(panel))
	_fit_quiz_panel(panel)

	# These bounds follow the frames baked into the artwork at half its native size.
	quiz_title = Label.new()
	quiz_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quiz_title.clip_text = true
	quiz_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 1.0))
	quiz_title.add_theme_font_size_override("font_size", QUIZ_TITLE_FONT_SIZE)
	quiz_title.text = "LOGIC CHALLENGE"
	_place_quiz_control(panel, quiz_title, Rect2(224, 70, 320, 32))

	quiz_question = Label.new()
	quiz_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quiz_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quiz_question.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0, 1.0))
	quiz_question.add_theme_font_size_override("font_size", 21)
	_place_quiz_control(panel, quiz_question, Rect2(91, 124, 586, 64))

	quiz_timer_label = Label.new()
	quiz_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quiz_timer_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35, 1.0))
	quiz_timer_label.add_theme_font_size_override("font_size", 16)
	_place_quiz_control(panel, quiz_timer_label, Rect2(109, 188, 550, 24))

	quiz_time_bar = ProgressBar.new()
	quiz_time_bar.show_percentage = false
	quiz_time_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var time_track := StyleBoxFlat.new()
	time_track.bg_color = Color(0.025, 0.065, 0.19)
	time_track.set_corner_radius_all(7)
	var time_fill := time_track.duplicate() as StyleBoxFlat
	time_fill.bg_color = Color(0.08, 0.46, 1.0)
	quiz_time_bar.add_theme_stylebox_override("background", time_track)
	quiz_time_bar.add_theme_stylebox_override("fill", time_fill)
	_place_quiz_control(panel, quiz_time_bar, Rect2(108, 234, 552, 16))

	for index in range(4):
		var answer_button := Button.new()
		answer_button.name = "Answer%d" % (index + 1)
		answer_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_quiz_button(answer_button, 16)
		answer_button.pressed.connect(_on_quiz_answer_pressed.bind(index))
		var column := index % 2
		var row := floori(index / 2.0)
		_place_quiz_control(panel, answer_button, Rect2(66 + 328 * column, 271 + 66 * row, 308, 47))
		quiz_answer_buttons.append(answer_button)

	quiz_cancel_button = Button.new()
	quiz_cancel_button.name = "Close"
	quiz_cancel_button.text = "TUTUP  (Esc)"
	_style_quiz_button(quiz_cancel_button, 20)
	quiz_cancel_button.pressed.connect(_cancel_quiz)
	_place_quiz_control(panel, quiz_cancel_button, Rect2(71, 407, 626, 39))

	quiz_timer = Timer.new()
	quiz_timer.name = "QuizTimer"
	quiz_timer.one_shot = true
	quiz_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	quiz_timer.timeout.connect(_on_quiz_timeout)
	add_child(quiz_timer)

func _fit_quiz_panel(panel: Control) -> void:
	var available := (quiz_overlay.size - Vector2(16.0, 16.0)).max(Vector2.ONE)
	var fit := minf(available.x / QUIZ_PANEL_SIZE.x, available.y / QUIZ_PANEL_SIZE.y)
	panel.scale = Vector2.ONE * fit
	panel.position = (quiz_overlay.size - QUIZ_PANEL_SIZE * fit) * 0.5

func _place_quiz_control(panel: Control, control: Control, bounds: Rect2) -> void:
	panel.add_child(control)
	control.position = bounds.position
	control.size = bounds.size

func _style_quiz_button(button: Button, font_size: int) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	var normal := StyleBoxEmpty.new()
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	button.add_theme_stylebox_override("normal", normal)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.24, 0.54, 0.84, 0.24)
	hover.set_corner_radius_all(6)
	hover.content_margin_left = 8.0
	hover.content_margin_right = 8.0
	button.add_theme_stylebox_override("hover", hover)
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.18, 0.50, 0.86, 0.43)
	button.add_theme_stylebox_override("pressed", pressed)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.draw_center = false
	focus.border_color = Color(0.43, 0.91, 1.0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)

func _on_switch_quiz_requested(switch_node: Node, question: Dictionary) -> void:
	var source := switch_node as LogicSwitch
	if source == null:
		return
	if quiz_overlay.visible or active_player == null:
		source.cancel_quiz(String(question.get("id", "")))
		return

	active_switch = source
	active_question = question.duplicate(true)
	quiz_title.text = "LOGIC CHALLENGE  —  %s" % source.switch_name
	var title_font := quiz_title.get_theme_font("font")
	var title_width := title_font.get_string_size(
		quiz_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, QUIZ_TITLE_FONT_SIZE
	).x
	var title_scale := minf(1.0, (quiz_title.size.x - 12.0) / title_width)
	quiz_title.add_theme_font_size_override("font_size", maxi(1, floori(QUIZ_TITLE_FONT_SIZE * title_scale)))
	quiz_question.text = String(question["question"])
	var q_len := quiz_question.text.length()
	var q_font_size := 21 if q_len <= 95 else (17 if q_len <= 125 else 15)
	quiz_question.add_theme_font_size_override("font_size", q_font_size)
	var options: Array = question["options"]
	for index in range(quiz_answer_buttons.size()):
		var opt_text := "%s. %s" % [ANSWER_LETTERS[index], String(options[index])]
		quiz_answer_buttons[index].text = opt_text
		var opt_font_size := 16 if opt_text.length() <= 34 else (13 if opt_text.length() <= 54 else 11)
		quiz_answer_buttons[index].add_theme_font_size_override("font_size", opt_font_size)

	var level_time_limit := float(question.get("time_limit", 15.0))
	quiz_timer.wait_time = source.quiz_time_limit if source.quiz_time_limit > 0.0 else level_time_limit
	quiz_timer.start()
	quiz_time_bar.max_value = quiz_timer.wait_time
	quiz_overlay.visible = true
	active_player.set_controls_enabled(false)
	_update_quiz_timer_display()
	quiz_answer_buttons[0].grab_focus()

func _on_quiz_answer_pressed(answer_index: int) -> void:
	if quiz_resolving or active_question.is_empty():
		return
	_finish_quiz(answer_index == int(active_question["correct_answer"]))

func _on_quiz_timeout() -> void:
	_finish_quiz(false)

func _finish_quiz(is_correct: bool) -> void:
	if quiz_resolving or active_switch == null or active_question.is_empty():
		return
	quiz_resolving = true
	quiz_timer.stop()
	var source := active_switch
	var question_id := String(active_question["id"])
	_hide_quiz()
	if is_instance_valid(source):
		source.resolve_quiz(question_id, is_correct)
	quiz_resolving = false

func _cancel_quiz() -> void:
	if active_switch and not active_question.is_empty() and is_instance_valid(active_switch):
		active_switch.cancel_quiz(String(active_question["id"]))
	quiz_timer.stop()
	_hide_quiz()
	quiz_resolving = false

func _hide_quiz() -> void:
	quiz_overlay.visible = false
	if active_player and is_instance_valid(active_player):
		active_player.set_controls_enabled(true)
	active_switch = null
	active_question.clear()

func _update_quiz_timer_display() -> void:
	var time_left := quiz_timer.time_left
	quiz_timer_label.text = "Waktu tersisa: %d detik" % ceili(time_left)
	quiz_time_bar.value = time_left

func _on_player_stats_changed(hp: int, max_hp: int, atk: int, defense: int) -> void:
	var hp_ratio := clampf(float(hp) / max_hp, 0.0, 1.0) if max_hp > 0 else 0.0
	health_material.set_shader_parameter("hp_ratio", hp_ratio)
	health_label.text = "HP: %d/%d" % [hp, max_hp]
	attack_label.text = "ATK: %d" % atk
	defense_label.text = "DEF: %d" % defense
	if hp <= 0 and quiz_overlay.visible:
		_cancel_quiz()

func _on_show_message(speaker: String, message: String) -> void:
	if dialog_panel and dialog_text:
		message_sequence += 1
		var current_sequence := message_sequence
		dialog_panel.visible = true
		dialog_text.text = "[%s]: %s" % [speaker, message]
		await get_tree().create_timer(6.0).timeout
		if current_sequence == message_sequence:
			dialog_panel.visible = false
