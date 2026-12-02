extends CanvasLayer

const SETTINGS_PATH := "user://settings.cfg"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const ACTIONS := [
	{"id": "move_up", "label": "Gerak atas"},
	{"id": "move_down", "label": "Gerak bawah"},
	{"id": "move_left", "label": "Gerak kiri"},
	{"id": "move_right", "label": "Gerak kanan"},
	{"id": "interact", "label": "Interaksi"},
	{"id": "attack", "label": "Serang"},
	{"id": "inventory", "label": "Inventory"}
]

var is_open: bool = false
var awaiting_rebind_action: String = ""
var overlay: Control
var pause_group: Control
var settings_group: Control
var confirm_group: Control
var menu_panel: PanelContainer
var panel_content: VBoxContainer
var pause_button: TextureButton
var bgm_volume_slider: HSlider
var sfx_volume_slider: HSlider
var feedback_label: Label
var settings_scale: float = 0.53

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_pause_action()
	_ensure_audio_buses()
	_load_settings()
	call_deferred("_route_player_sfx")
	_build_ui()
	overlay.visible = false

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if not is_open:
		if not get_tree().paused and event.is_action_pressed("pause_menu") and not (key_event and key_event.echo):
			_open_pause_menu()
			get_viewport().set_input_as_handled()
		return

	if not awaiting_rebind_action.is_empty():
		if key_event and key_event.pressed and not key_event.echo:
			get_viewport().set_input_as_handled()
			if key_event.physical_keycode == KEY_ESCAPE or key_event.keycode == KEY_ESCAPE:
				awaiting_rebind_action = ""
				_show_controls()
			else:
				_apply_rebind(key_event)
		return

	if event.is_action_pressed("pause_menu") and not (key_event and key_event.echo):
		_close_pause_menu()
		get_viewport().set_input_as_handled()

func _register_pause_action() -> void:
	if not InputMap.has_action("pause_menu"):
		InputMap.add_action("pause_menu")
	var escape_key := InputEventKey.new()
	escape_key.physical_keycode = KEY_ESCAPE
	if not InputMap.action_has_event("pause_menu", escape_key):
		InputMap.action_add_event("pause_menu", escape_key)

func _ensure_audio_buses() -> void:
	for bus_name in ["BGM", "SFX"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var bus_index := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bus_index, bus_name)
		AudioServer.set_bus_send(bus_index, "Master")

func _route_player_sfx() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		var attack_player := player.get_node_or_null("AttackSFX") as AudioStreamPlayer
		if attack_player:
			attack_player.bus = "SFX"

func _build_ui() -> void:
	pause_button = TextureButton.new()
	pause_button.name = "PauseButton"
	pause_button.texture_normal = null
	pause_button.texture_hover = null
	pause_button.texture_pressed = null
	pause_button.ignore_texture_size = true
	pause_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -40.0
	pause_button.offset_right = -6.0
	pause_button.offset_top = 3.0
	pause_button.offset_bottom = 36.0
	pause_button.tooltip_text = "Jeda (Esc)"
	pause_button.focus_mode = Control.FOCUS_ALL
	pause_button.pressed.connect(_open_pause_menu)
	add_child(pause_button)

	overlay = Control.new()
	overlay.name = "PauseOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.02, 0.035, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	pause_group = Control.new()
	pause_group.name = "PauseArtAndButtons"
	pause_group.anchor_left = 0.5
	pause_group.anchor_top = 0.5
	pause_group.anchor_right = 0.5
	pause_group.anchor_bottom = 0.5
	pause_group.offset_left = -144.0
	pause_group.offset_top = -165.0
	pause_group.offset_right = 144.0
	pause_group.offset_bottom = 165.0
	overlay.add_child(pause_group)

	var pause_art := TextureRect.new()
	pause_art.name = "PauseArt"
	pause_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_art.texture = load("res://assets/pixel_art_ui_pause_menu_pack/01_panels/panel_pause_full.png")
	pause_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pause_art.stretch_mode = TextureRect.STRETCH_SCALE
	pause_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_group.add_child(pause_art)

	var hitboxes := Control.new()
	hitboxes.name = "PauseButtonHitboxes"
	hitboxes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hitboxes.mouse_filter = Control.MOUSE_FILTER_PASS
	pause_group.add_child(hitboxes)
	var resume := _create_pause_hitbox("ResumeHitbox", Rect2(26.0, 74.0, 236.0, 49.0), _close_pause_menu)
	var restart := _create_pause_hitbox("RestartHitbox", Rect2(26.0, 136.0, 236.0, 50.0), _restart_level)
	var settings := _create_pause_hitbox("SettingsHitbox", Rect2(26.0, 193.0, 236.0, 51.0), _show_settings)
	var exit := _create_pause_hitbox("ExitHitbox", Rect2(26.0, 253.0, 236.0, 50.0), _show_exit_confirmation)
	hitboxes.add_child(resume)
	hitboxes.add_child(restart)
	hitboxes.add_child(settings)
	hitboxes.add_child(exit)
	resume.focus_neighbor_bottom = restart.get_path()
	restart.focus_neighbor_top = resume.get_path()
	restart.focus_neighbor_bottom = settings.get_path()
	settings.focus_neighbor_top = restart.get_path()
	settings.focus_neighbor_bottom = exit.get_path()
	exit.focus_neighbor_top = settings.get_path()

	settings_group = _create_art_group(
		"SettingsArt",
		"res://assets/pixel_art_ui_pause_menu_pack/01_panels/panel_settings_full.png",
		Vector2(522.0, 600.0),
		settings_scale
	)
	_build_settings_art_controls()

	confirm_group = _create_art_group(
		"ConfirmArt",
		"res://assets/pixel_art_ui_pause_menu_pack/01_panels/panel_confirm_exit_full.png",
		Vector2(620.0, 606.0),
		settings_scale
	)
	var confirm_buttons := Control.new()
	confirm_buttons.name = "ConfirmButtons"
	confirm_buttons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_group.add_child(confirm_buttons)
	confirm_buttons.add_child(_create_pause_hitbox(
		"ConfirmYesHitbox",
		Rect2(54.0 * settings_scale, 425.0 * settings_scale, 249.0 * settings_scale, 112.0 * settings_scale),
		_exit_to_main_menu
	))
	confirm_buttons.add_child(_create_pause_hitbox(
		"ConfirmNoHitbox",
		Rect2(319.0 * settings_scale, 425.0 * settings_scale, 249.0 * settings_scale, 112.0 * settings_scale),
		_show_main_menu
	))

	menu_panel = PanelContainer.new()
	menu_panel.name = "MenuPanel"
	menu_panel.anchor_left = 0.5
	menu_panel.anchor_top = 0.5
	menu_panel.anchor_right = 0.5
	menu_panel.anchor_bottom = 0.5
	menu_panel.offset_left = -235.0
	menu_panel.offset_top = -170.0
	menu_panel.offset_right = 235.0
	menu_panel.offset_bottom = 170.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.07, 0.105, 0.98)
	panel_style.border_color = Color(0.78, 0.59, 0.25, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 22.0
	panel_style.content_margin_right = 22.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	menu_panel.visible = false
	overlay.add_child(menu_panel)

	panel_content = VBoxContainer.new()
	panel_content.add_theme_constant_override("separation", 4)
	menu_panel.add_child(panel_content)
	_show_main_menu()

func _create_art_group(group_name: String, texture_path: String, texture_size: Vector2, scale_factor: float) -> Control:
	var group := Control.new()
	group.name = group_name
	group.anchor_left = 0.5
	group.anchor_top = 0.5
	group.anchor_right = 0.5
	group.anchor_bottom = 0.5
	var scaled_size := texture_size * scale_factor
	group.offset_left = -scaled_size.x * 0.5
	group.offset_top = -scaled_size.y * 0.5
	group.offset_right = scaled_size.x * 0.5
	group.offset_bottom = scaled_size.y * 0.5
	group.visible = false
	overlay.add_child(group)

	var art := TextureRect.new()
	art.name = "Background"
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.texture = load(texture_path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(art)
	return group

func _build_settings_art_controls() -> void:
	var scale_factor := settings_scale
	for y in [163.0, 266.0]:
		var clear_track := ColorRect.new()
		clear_track.position = Vector2(256.0, y) * scale_factor
		clear_track.size = Vector2(210.0, 44.0) * scale_factor
		clear_track.color = Color(0.125, 0.157, 0.247, 1.0)
		clear_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		settings_group.add_child(clear_track)

	bgm_volume_slider = _create_art_slider(
		"BgmVolumeSlider",
		Vector2(256.0, 165.0) * scale_factor,
		Vector2(210.0, 40.0) * scale_factor,
		_get_bus_volume("BGM")
	)
	bgm_volume_slider.value_changed.connect(_on_bgm_volume_changed)
	settings_group.add_child(bgm_volume_slider)

	sfx_volume_slider = _create_art_slider(
		"SfxVolumeSlider",
		Vector2(256.0, 268.0) * scale_factor,
		Vector2(210.0, 40.0) * scale_factor,
		_get_bus_volume("SFX")
	)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	settings_group.add_child(sfx_volume_slider)

	settings_group.add_child(_create_pause_hitbox(
		"ControlsHitbox",
		Rect2(35.0 * scale_factor, 350.0 * scale_factor, 450.0 * scale_factor, 105.0 * scale_factor),
		_show_controls
	))
	settings_group.add_child(_create_pause_hitbox(
		"SettingsBackHitbox",
		Rect2(42.0 * scale_factor, 462.0 * scale_factor, 438.0 * scale_factor, 96.0 * scale_factor),
		_show_main_menu
	))

func _create_art_slider(slider_name: String, slider_position: Vector2, slider_size: Vector2, initial_value: float) -> HSlider:
	var slider := HSlider.new()
	slider.name = slider_name
	slider.position = slider_position
	slider.size = slider_size
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = initial_value
	slider.focus_mode = Control.FOCUS_ALL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.1, 0.16, 1.0)
	track.border_color = Color(0.72, 0.51, 0.32, 1.0)
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	var filled_track := StyleBoxFlat.new()
	filled_track.bg_color = Color(0.2, 0.78, 0.86, 1.0)
	filled_track.set_corner_radius_all(2)
	var knob := StyleBoxFlat.new()
	knob.bg_color = Color(0.91, 0.71, 0.43, 1.0)
	knob.border_color = Color(0.24, 0.16, 0.12, 1.0)
	knob.set_border_width_all(1)
	knob.content_margin_left = 4.0
	knob.content_margin_right = 4.0
	knob.content_margin_top = 6.0
	knob.content_margin_bottom = 6.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled_track)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled_track)
	slider.add_theme_stylebox_override("grabber", knob)
	slider.add_theme_stylebox_override("grabber_highlight", knob)
	return slider

func _create_pause_hitbox(button_name: String, rect: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.position = rect.position
	button.size = rect.size
	button.text = ""
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.65, 0.8, 1.0, 0.12)
	hover_style.set_corner_radius_all(7)
	button.add_theme_stylebox_override("hover", hover_style)
	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = Color(0.65, 0.8, 1.0, 0.2)
	pressed_style.set_corner_radius_all(7)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.pressed.connect(callback)
	return button

func _show_main_menu() -> void:
	_clear_panel()
	pause_group.visible = true
	settings_group.visible = false
	confirm_group.visible = false
	menu_panel.visible = false
	var resume_button := pause_group.get_node("PauseButtonHitboxes/ResumeHitbox") as Button
	if resume_button:
		resume_button.grab_focus()

func _show_settings() -> void:
	awaiting_rebind_action = ""
	pause_group.visible = false
	settings_group.visible = true
	confirm_group.visible = false
	menu_panel.visible = false
	_clear_panel()
	bgm_volume_slider.value = _get_bus_volume("BGM")
	sfx_volume_slider.value = _get_bus_volume("SFX")

func _show_controls() -> void:
	awaiting_rebind_action = ""
	pause_group.visible = false
	settings_group.visible = false
	confirm_group.visible = false
	menu_panel.visible = true
	_clear_panel()
	_add_title("ATUR KONTROL")
	_add_controls_editor(_show_settings)

func _add_controls_editor(back_callback: Callable) -> void:
	var controls_grid := GridContainer.new()
	controls_grid.columns = 2
	controls_grid.add_theme_constant_override("h_separation", 10)
	controls_grid.add_theme_constant_override("v_separation", 3)
	panel_content.add_child(controls_grid)

	for action_data in ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var action_label := Label.new()
		action_label.text = action_data["label"]
		action_label.add_theme_font_size_override("font_size", 11)
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(action_label)

		var bind_button := Button.new()
		bind_button.custom_minimum_size = Vector2(88.0, 22.0)
		bind_button.text = _get_action_key_name(action_data["id"])
		bind_button.pressed.connect(_begin_rebind.bind(action_data["id"]))
		row.add_child(bind_button)
		controls_grid.add_child(row)

	feedback_label = Label.new()
	feedback_label.text = "Serang juga dapat dilakukan dengan klik kiri."
	feedback_label.add_theme_font_size_override("font_size", 11)
	feedback_label.add_theme_color_override("font_color", Color(0.78, 0.82, 0.9, 1.0))
	panel_content.add_child(feedback_label)
	_add_button("Kembali", back_callback)

func _show_exit_confirmation() -> void:
	pause_group.visible = false
	settings_group.visible = false
	confirm_group.visible = true
	menu_panel.visible = false
	_clear_panel()

func _add_title(text: String) -> void:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.47, 1.0))
	panel_content.add_child(title)

func _add_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 27.0
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	panel_content.add_child(button)

func _clear_panel() -> void:
	for child in panel_content.get_children():
		panel_content.remove_child(child)
		child.queue_free()

func _open_pause_menu() -> void:
	if get_tree().paused:
		return
	is_open = true
	get_tree().paused = true
	overlay.visible = true
	pause_button.visible = false
	_show_main_menu()

func _close_pause_menu() -> void:
	awaiting_rebind_action = ""
	is_open = false
	overlay.visible = false
	pause_button.visible = true
	get_tree().paused = false

func _restart_level() -> void:
	var current_path := get_tree().current_scene.scene_file_path
	get_tree().paused = false
	if ResourceLoader.exists(current_path):
		GameTimer.restart_for_scene(current_path)
		Player.restore_level_start_progress(current_path)
		get_tree().change_scene_to_file(current_path)

func _exit_to_main_menu() -> void:
	get_tree().paused = false
	GameTimer.stop_run()
	get_tree().change_scene_to_file(MAIN_MENU_PATH)

func _begin_rebind(action: String) -> void:
	awaiting_rebind_action = action
	feedback_label.text = "Tekan tombol baru untuk %s (Esc untuk batal)." % _action_label(action)

func _apply_rebind(key_event: InputEventKey) -> void:
	var key_code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if key_code == KEY_NONE:
		return
	for action_data in ACTIONS:
		var other_action: String = action_data["id"]
		if other_action != awaiting_rebind_action and _get_action_key_code(other_action) == key_code:
			feedback_label.text = "Tombol itu sudah digunakan untuk %s." % action_data["label"]
			return

	_set_action_key(awaiting_rebind_action, key_code)
	awaiting_rebind_action = ""
	_save_settings()
	_show_controls()

func _get_action_key_name(action: String) -> String:
	var key_code := _get_action_key_code(action)
	return OS.get_keycode_string(key_code) if key_code != KEY_NONE else "Belum diatur"

func _get_action_key_code(action: String) -> Key:
	if not InputMap.has_action(action):
		return KEY_NONE
	for event in InputMap.action_get_events(action):
		var key_event := event as InputEventKey
		if key_event:
			return key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	return KEY_NONE

func _set_action_key(action: String, key_code: Key) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	if key_code == KEY_NONE:
		return
	var new_key := InputEventKey.new()
	new_key.physical_keycode = key_code
	InputMap.action_add_event(action, new_key)

func _action_label(action: String) -> String:
	for action_data in ACTIONS:
		if action_data["id"] == action:
			return action_data["label"]
	return action

func _get_bus_volume(bus_name: String) -> float:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return 1.0
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	var db := AudioServer.get_bus_volume_db(bus_index)
	return db_to_linear(db) if db > -80.0 else 0.0

func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(value, 0.0001)))
		AudioServer.set_bus_mute(bus_index, is_zero_approx(value))
	_save_settings()

func _on_bgm_volume_changed(value: float) -> void:
	_set_bus_volume("BGM", value)

func _on_sfx_volume_changed(value: float) -> void:
	_set_bus_volume("SFX", value)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	var legacy_volume := clampf(float(config.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	var bgm_volume := clampf(float(config.get_value("audio", "bgm_volume", 1.0)), 0.0, 1.0)
	var sfx_volume := clampf(float(config.get_value("audio", "sfx_volume", legacy_volume)), 0.0, 1.0)
	var bgm_bus := AudioServer.get_bus_index("BGM")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if bgm_bus >= 0:
		AudioServer.set_bus_volume_db(bgm_bus, linear_to_db(maxf(bgm_volume, 0.0001)))
		AudioServer.set_bus_mute(bgm_bus, is_zero_approx(bgm_volume))
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(maxf(sfx_volume, 0.0001)))
		AudioServer.set_bus_mute(sfx_bus, is_zero_approx(sfx_volume))
	for action_data in ACTIONS:
		var action: String = action_data["id"]
		var key_code := int(config.get_value("controls", action, -1))
		if key_code > 0 or (action == "inventory" and key_code == KEY_NONE):
			_set_action_key(action, key_code as Key)
	# Preserve an existing gameplay binding if it already uses the inventory key.
	var inventory_key := _get_action_key_code("inventory")
	if inventory_key != KEY_NONE:
		for action_data in ACTIONS:
			var action: String = action_data["id"]
			if action != "inventory" and _get_action_key_code(action) == inventory_key:
				_set_action_key("inventory", KEY_NONE)
				break

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "bgm_volume", _get_bus_volume("BGM"))
	config.set_value("audio", "sfx_volume", _get_bus_volume("SFX"))
	for action_data in ACTIONS:
		var action: String = action_data["id"]
		config.set_value("controls", action, _get_action_key_code(action))
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Gagal menyimpan pengaturan game: %s" % error_string(error))
