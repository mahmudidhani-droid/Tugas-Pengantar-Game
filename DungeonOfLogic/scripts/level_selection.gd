extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const ASSET_ROOT := "res://assets/dungeon_of_logic_ui_assets/"

@onready var rows_container: VBoxContainer = $RowsScroll/Rows
@onready var progress_label: Label = $ProgressLabel
@onready var locked_message: Label = $LockedMessage
@onready var save_manager: Node = get_node("/root/SaveManager")

func _ready() -> void:
	_build_level_rows()
	_update_progress()

func _build_level_rows() -> void:
	for child in rows_container.get_children():
		rows_container.remove_child(child)
		child.queue_free()

	var normal_style := _row_style(Color(0.045, 0.091, 0.19), Color(0.22, 0.35, 0.53))
	var highlight_style := _row_style(Color(0.09, 0.16, 0.30), Color(0.58, 0.71, 0.88))
	for level_data in save_manager.get_levels():
		var level_id: String = level_data["id"]
		var is_unlocked: bool = save_manager.is_level_unlocked(level_id)
		var is_completed: bool = save_manager.is_level_completed(level_id)
		var row := Button.new()
		row.custom_minimum_size.y = 26.0
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.focus_mode = Control.FOCUS_ALL
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_theme_stylebox_override("normal", normal_style)
		for state in ["hover", "pressed", "focus"]:
			row.add_theme_stylebox_override(state, highlight_style)

		var crystal_icon := _add_row_icon(row, "05_icons/icon_crystal_blue.png", Vector2(14, 3))
		if not is_unlocked:
			crystal_icon.modulate = Color(0.55, 0.65, 0.8)

		var name_label := Label.new()
		name_label.position = Vector2(46, 0)
		name_label.size = Vector2(120, 26)
		name_label.text = String(level_data["name"])
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0) if is_unlocked else Color(0.6, 0.64, 0.75, 1.0))
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_label)

		var status_label := Label.new()
		status_label.position = Vector2(226, 0)
		status_label.size = Vector2(78, 26)
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_label.add_theme_font_size_override("font_size", 10)
		status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_completed:
			status_label.text = "SELESAI"
			status_label.add_theme_color_override("font_color", Color(0.28, 1.0, 0.32, 1.0))
			_add_row_icon(row, "05_icons/icon_checkmark_green.png", Vector2(204, 3))
		elif is_unlocked:
			status_label.text = "TERBUKA"
			status_label.add_theme_color_override("font_color", Color(0.42, 0.86, 1.0, 1.0))
		else:
			status_label.text = "TERKUNCI"
			status_label.add_theme_color_override("font_color", Color(0.7, 0.74, 0.84, 1.0))
			_add_row_icon(row, "05_icons/icon_padlock_locked.png", Vector2(204, 3))
		row.add_child(status_label)

		row.pressed.connect(_on_level_selected.bind(level_data, is_unlocked))
		rows_container.add_child(row)

func _row_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

func _add_row_icon(row: Button, texture_path: String, icon_position: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.position = icon_position
	icon.size = Vector2(20, 20)
	icon.texture = load(ASSET_ROOT + texture_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	return icon

func _on_level_selected(level_data: Dictionary, is_unlocked: bool) -> void:
	if not is_unlocked:
		locked_message.text = "Level ini belum terbuka. Selesaikan level sebelumnya terlebih dahulu."
		locked_message.visible = true
		return
	locked_message.visible = false
	Player.reset_progress()
	var scene_path: String = level_data["scene"]
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Gagal membuka %s: %s" % [scene_path, error_string(error)])

func _update_progress() -> void:
	var levels: Array = save_manager.get_levels()
	var total: int = levels.size()
	progress_label.text = "PROGRES: %d / %d LEVEL" % [save_manager.get_completed_count(), total]

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_PATH)

func _on_close_pressed() -> void:
	_on_back_pressed()
