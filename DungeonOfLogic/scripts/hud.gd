extends CanvasLayer
class_name GameHUD

const INVENTORY_SCENE := preload("res://scenes/inventory_ui.tscn")

@onready var hp_bar: ProgressBar = $TopPanel/HPBar
@onready var stats_label: Label = $TopPanel/StatsLabel
@onready var dialog_panel: Panel = $DialogPanel
@onready var dialog_text: Label = $DialogPanel/DialogLabel

var message_sequence: int = 0
var hp_fill_style: StyleBoxFlat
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
var timer_label: Label
var coin_label: Label
const ANSWER_LETTERS: Array[String] = ["A", "B", "C", "D"]

func _ready() -> void:
	var hp_background := StyleBoxFlat.new()
	hp_background.bg_color = Color(0.035, 0.055, 0.09, 0.95)
	hp_background.set_corner_radius_all(3)
	hp_background.set_border_width_all(1)
	hp_background.border_color = Color(0.25, 0.48, 0.68, 1)
	hp_bar.add_theme_stylebox_override("background", hp_background)

	hp_fill_style = StyleBoxFlat.new()
	hp_fill_style.bg_color = Color(0.2, 0.82, 0.38, 1)
	hp_fill_style.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("fill", hp_fill_style)
	stats_label.offset_right = minf(stats_label.offset_right, 430.0)
	_build_timer_hud()
	_build_coin_hud()
	_build_quiz_ui()
	GameTimer.begin_for_scene(get_tree().current_scene.scene_file_path)
	GameTimer.time_updated.connect(_on_game_time_updated)
	_on_game_time_updated(GameTimer.get_elapsed_seconds())

	active_player = get_tree().get_first_node_in_group("player") as Player
	if active_player:
		active_player.stats_changed.connect(_on_player_stats_changed)
		active_player.show_message.connect(_on_show_message)
		active_player.emit_stats()
		var inventory_ui := INVENTORY_SCENE.instantiate()
		inventory_ui.player = active_player
		add_child(inventory_ui)

	for node in get_tree().get_nodes_in_group("logic_switch"):
		var logic_switch := node as LogicSwitch
		if logic_switch and not logic_switch.quiz_requested.is_connected(_on_switch_quiz_requested):
			logic_switch.quiz_requested.connect(_on_switch_quiz_requested)

func _build_timer_hud() -> void:
	var timer_hud := Control.new()
	timer_hud.name = "TimerHUD"
	timer_hud.anchor_left = 1.0
	timer_hud.anchor_right = 1.0
	timer_hud.anchor_top = 0.0
	timer_hud.anchor_bottom = 0.0
	timer_hud.offset_left = -156.0
	timer_hud.offset_right = -6.0
	timer_hud.offset_top = 2.0
	timer_hud.offset_bottom = 37.0
	timer_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(timer_hud)

	var timer_texture := TextureRect.new()
	timer_texture.name = "TimerArtwork"
	timer_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	timer_texture.texture = load("res://assets/timer_hud_strip.png")
	timer_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	timer_texture.stretch_mode = TextureRect.STRETCH_SCALE
	timer_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_hud.add_child(timer_texture)

	timer_label = Label.new()
	timer_label.name = "ElapsedTime"
	timer_label.position = Vector2(50.0, 7.0)
	timer_label.size = Vector2(50.0, 21.0)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 11)
	timer_label.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0, 1.0))
	timer_label.add_theme_color_override("font_outline_color", Color(0.015, 0.02, 0.04, 1.0))
	timer_label.add_theme_constant_override("outline_size", 1)
	timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_hud.add_child(timer_label)

func _build_coin_hud() -> void:
	var coin_hud := PanelContainer.new()
	coin_hud.name = "CoinHUD"
	coin_hud.anchor_left = 1.0
	coin_hud.anchor_top = 0.0
	coin_hud.anchor_right = 1.0
	coin_hud.anchor_bottom = 0.0
	coin_hud.offset_left = -200.0
	coin_hud.offset_right = -164.0
	coin_hud.offset_top = 5.0
	coin_hud.offset_bottom = 31.0
	coin_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin_style := StyleBoxFlat.new()
	coin_style.bg_color = Color(0.025, 0.035, 0.07, 0.88)
	coin_style.border_color = Color(0.82, 0.63, 0.28, 0.95)
	coin_style.set_border_width_all(1)
	coin_style.set_corner_radius_all(4)
	coin_hud.add_theme_stylebox_override("panel", coin_style)
	add_child(coin_hud)

	coin_label = Label.new()
	coin_label.name = "CoinBalance"
	coin_label.text = "0"
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coin_label.add_theme_font_size_override("font_size", 9)
	coin_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35, 1.0))
	coin_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.01, 1.0))
	coin_label.add_theme_constant_override("outline_size", 1)
	coin_hud.add_child(coin_label)
	_update_coin_hud()

func _on_game_time_updated(elapsed_seconds: int) -> void:
	if timer_label:
		timer_label.text = GameTimer.format_time(elapsed_seconds)
	_update_coin_hud()

func _process(_delta: float) -> void:
	if quiz_overlay and quiz_overlay.visible and quiz_timer and quiz_timer.is_stopped() == false:
		_update_quiz_timer_display()
	_update_coin_hud()

func _update_coin_hud() -> void:
	if not coin_label:
		return
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		coin_label.text = "◆ %d" % int(save_manager.total_coins)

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

	var panel := PanelContainer.new()
	panel.name = "QuizPanel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -250.0
	panel.offset_top = -160.0
	panel.offset_right = 250.0
	panel.offset_bottom = 160.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.047, 0.075, 0.99)
	panel_style.border_color = Color(0.86, 0.65, 0.28, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 16.0
	panel_style.content_margin_right = 16.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", panel_style)
	quiz_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)

	quiz_title = Label.new()
	quiz_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 1.0))
	quiz_title.add_theme_font_size_override("font_size", 20)
	quiz_title.text = "LOGIC CHALLENGE"
	content.add_child(quiz_title)

	quiz_question = Label.new()
	quiz_question.custom_minimum_size.y = 56.0
	quiz_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quiz_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quiz_question.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0, 1.0))
	quiz_question.add_theme_font_size_override("font_size", 15)
	content.add_child(quiz_question)

	quiz_timer_label = Label.new()
	quiz_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_timer_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35, 1.0))
	quiz_timer_label.add_theme_font_size_override("font_size", 12)
	content.add_child(quiz_timer_label)

	quiz_time_bar = ProgressBar.new()
	quiz_time_bar.custom_minimum_size.y = 11.0
	quiz_time_bar.show_percentage = false
	content.add_child(quiz_time_bar)

	var answers_grid := GridContainer.new()
	answers_grid.columns = 2
	answers_grid.add_theme_constant_override("h_separation", 8)
	answers_grid.add_theme_constant_override("v_separation", 6)
	content.add_child(answers_grid)

	for index in range(4):
		var answer_button := Button.new()
		answer_button.name = "Answer%d" % (index + 1)
		answer_button.custom_minimum_size = Vector2(220.0, 49.0)
		answer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer_button.focus_mode = Control.FOCUS_ALL
		answer_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		answer_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer_button.add_theme_font_size_override("font_size", 12)
		answer_button.add_theme_stylebox_override("normal", _quiz_button_style(Color(0.08, 0.105, 0.16, 1.0)))
		answer_button.add_theme_stylebox_override("hover", _quiz_button_style(Color(0.14, 0.19, 0.26, 1.0)))
		answer_button.add_theme_stylebox_override("pressed", _quiz_button_style(Color(0.18, 0.24, 0.32, 1.0)))
		answer_button.add_theme_stylebox_override("focus", _quiz_button_style(Color(0.12, 0.17, 0.24, 1.0)))
		answer_button.pressed.connect(_on_quiz_answer_pressed.bind(index))
		answers_grid.add_child(answer_button)
		quiz_answer_buttons.append(answer_button)

	quiz_cancel_button = Button.new()
	quiz_cancel_button.text = "TUTUP  (Esc)"
	quiz_cancel_button.custom_minimum_size.y = 28.0
	quiz_cancel_button.focus_mode = Control.FOCUS_ALL
	quiz_cancel_button.pressed.connect(_cancel_quiz)
	content.add_child(quiz_cancel_button)

	quiz_timer = Timer.new()
	quiz_timer.name = "QuizTimer"
	quiz_timer.one_shot = true
	quiz_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	quiz_timer.timeout.connect(_on_quiz_timeout)
	add_child(quiz_timer)

func _quiz_button_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color(0.63, 0.48, 0.25, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style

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
	quiz_question.text = String(question["question"])
	var options: Array = question["options"]
	for index in range(quiz_answer_buttons.size()):
		quiz_answer_buttons[index].text = "%s. %s" % [ANSWER_LETTERS[index], String(options[index])]

	quiz_timer.wait_time = maxf(0.1, source.quiz_time_limit)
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
	if hp_bar:
		hp_bar.max_value = max_hp
		hp_bar.value = hp
		var hp_ratio: float = float(hp) / max_hp if max_hp > 0 else 0.0
		if hp_ratio <= 0.25:
			hp_fill_style.bg_color = Color(0.9, 0.16, 0.16, 1)
		elif hp_ratio <= 0.5:
			hp_fill_style.bg_color = Color(1.0, 0.58, 0.12, 1)
		else:
			hp_fill_style.bg_color = Color(0.2, 0.82, 0.38, 1)
		hp_bar.queue_redraw()
	if stats_label:
		stats_label.text = "HP: %d/%d  |  ATK: %d  |  DEF: %d" % [hp, max_hp, atk, defense]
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
