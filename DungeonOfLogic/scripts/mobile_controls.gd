extends Node2D

const ARROW_ATLAS: Texture2D = preload("res://assets/pixel_art_ui_pause_menu_pack/02_buttons/tombol gerak.png")
const SWORD_ART: Texture2D = preload("res://assets/pixel_art_ui_pause_menu_pack/02_buttons/Tombol Serang.png")
const HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")

const MARGIN := 14.0
const D_PAD_CELL_SIZE := 42.0
const ARROW_ART_SIZE := 39.0
const SWORD_SIZE := 62.0
const INTERACT_SIZE := 42.0
const ACTION_GAP := 8.0
const INTERACT_LABEL := "E"
const SOURCE_IMAGE_SIZE := 1254.0
const NORMAL_COLOR := Color(1.0, 1.0, 1.0, 0.92)
const PRESSED_COLOR := Color(0.68, 0.86, 1.0)

const ARROW_REGIONS := {
	"move_up": Rect2(85, 80, 480, 480),
	"move_down": Rect2(687, 80, 480, 480),
	"move_left": Rect2(85, 687, 480, 480),
	"move_right": Rect2(687, 687, 480, 480)
}
const SKILL_LABELS := {
	"angel_divine_crescent": "Crescent",
	"angel_celestial_wings": "Wings",
	"angel_heaven_judgment": "Judgment"
}

var player: Player
var _buttons: Dictionary[String, TouchScreenButton] = {}
var _focused := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for action in ARROW_REGIONS:
		var arrow := _add_art_button(action, ARROW_ATLAS, ARROW_REGIONS[action], D_PAD_CELL_SIZE, ARROW_ART_SIZE)
		arrow.passby_press = true
	_add_art_button("attack", SWORD_ART, Rect2(19, 19, 1216, 1216), SWORD_SIZE, SWORD_SIZE)
	_add_text_button("interact", INTERACT_LABEL, Vector2.ONE * INTERACT_SIZE, 18)
	if player.active_playable_hero_id == HERO_DATABASE.ANGEL_OF_HANHAN_ID:
		_add_text_button("angel_sprint", "Lari", Vector2(66, 38))
		for action in SKILL_LABELS:
			_add_text_button(action, SKILL_LABELS[action], Vector2(52, 38))

	get_viewport().size_changed.connect(_layout_buttons)
	player.controls_enabled_changed.connect(_refresh_visibility)
	_layout_buttons()
	_refresh_visibility()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED:
			_refresh_visibility()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_focused = false
			_refresh_visibility()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_focused = true
			_layout_buttons()
			_refresh_visibility()


func _refresh_visibility() -> void:
	visible = _focused and not get_tree().paused and is_instance_valid(player) and player.controls_enabled


func _layout_buttons() -> void:
	var area := get_viewport_rect()
	if OS.has_feature("mobile"):
		var safe_area := Rect2(DisplayServer.get_display_safe_area())
		var screen_to_viewport := get_viewport().get_screen_transform().affine_inverse()
		var safe_viewport := area.intersection(screen_to_viewport * safe_area)
		if safe_viewport.has_area():
			area = safe_viewport

	var pad := Vector2(area.position.x + MARGIN + D_PAD_CELL_SIZE * 1.5,
		area.end.y - MARGIN - D_PAD_CELL_SIZE * 0.5)
	_buttons["move_up"].position = pad + Vector2.UP * D_PAD_CELL_SIZE
	_buttons["move_down"].position = pad
	_buttons["move_left"].position = pad + Vector2.LEFT * D_PAD_CELL_SIZE
	_buttons["move_right"].position = pad + Vector2.RIGHT * D_PAD_CELL_SIZE

	var corner := area.end - Vector2(MARGIN, MARGIN)
	_buttons["attack"].position = corner - Vector2.ONE * SWORD_SIZE * 0.5
	var interact_radius := INTERACT_SIZE * 0.5
	_buttons["interact"].position = corner - Vector2(SWORD_SIZE + ACTION_GAP + interact_radius, interact_radius)
	if _buttons.has("angel_sprint"):
		_buttons["angel_sprint"].position = corner - Vector2(101, 69)
		var skill_position := corner - Vector2(138, 114)
		for action in SKILL_LABELS:
			_buttons[action].position = skill_position
			skill_position.x += 56.0


func _make_button(action: String, size: Vector2) -> TouchScreenButton:
	var button := TouchScreenButton.new()
	button.name = action
	button.action = action
	var hitbox := RectangleShape2D.new()
	hitbox.size = size
	button.shape = hitbox
	button.shape_centered = false
	button.modulate = NORMAL_COLOR
	button.pressed.connect(func() -> void: button.modulate = PRESSED_COLOR)
	button.released.connect(func() -> void: button.modulate = NORMAL_COLOR)
	add_child(button)
	_buttons[action] = button
	return button


func _add_art_button(action: String, sheet: Texture2D, region: Rect2, touch_size: float, art_size: float) -> TouchScreenButton:
	# Regions follow the supplied artwork and scale with the imported texture.
	var import_scale := sheet.get_size() / SOURCE_IMAGE_SIZE
	var texture := AtlasTexture.new()
	texture.atlas = sheet
	texture.region = Rect2((region.position * import_scale).round(), (region.size * import_scale).round())
	texture.filter_clip = true
	var button := _make_button(action, Vector2.ONE * touch_size)
	var art := Sprite2D.new()
	art.texture = texture
	art.scale = Vector2.ONE * art_size / texture.get_size()
	button.add_child(art)
	return button


func _add_text_button(action: String, title: String, size: Vector2, font_size := 10) -> void:
	var button := _make_button(action, size)
	var panel := Panel.new()
	panel.position = -size * 0.5
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.064, 0.19)
	style.border_color = Color(0.94, 0.70, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	button.add_child(panel)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
	label.add_theme_font_size_override("font_size", font_size)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(label)
