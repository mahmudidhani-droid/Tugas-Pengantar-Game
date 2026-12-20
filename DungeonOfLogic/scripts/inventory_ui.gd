extends CanvasLayer

const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const LEVEL_PORTAL := preload("res://scripts/level_portal.gd")

@export var item_style: StyleBox

var player: Player:
	set(value):
		if player == value:
			return
		if is_instance_valid(player):
			player.stats_changed.disconnect(_on_player_stats_changed)
		player = value
		if is_instance_valid(player):
			player.stats_changed.connect(_on_player_stats_changed)

@onready var open_button: Button = $OpenButton
@onready var overlay: ColorRect = $Modal/Overlay
@onready var stats_label: Label = %StatsLabel
@onready var feedback_label: Label = %FeedbackLabel
@onready var empty_label: Label = %EmptyLabel
@onready var scroll: ScrollContainer = %Scroll
@onready var item_list: VBoxContainer = %ItemList
@onready var close_button: Button = %CloseButton

func _ready() -> void:
	open_button.pressed.connect(_open_inventory)
	close_button.pressed.connect(_close_inventory)

func _input(event: InputEvent) -> void:
	if overlay.visible:
		if event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel"):
			_close_inventory()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and _open_inventory():
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if is_instance_valid(overlay) and overlay.visible:
		get_tree().paused = false

func _open_inventory() -> bool:
	if get_tree().paused or not is_instance_valid(player) or not player.controls_enabled:
		return false
	_update_stats_label()
	_refresh_items()
	get_tree().paused = true
	open_button.hide()
	overlay.show()
	scroll.scroll_vertical = 0
	close_button.grab_focus()
	return true

func _close_inventory() -> void:
	overlay.hide()
	open_button.show()
	get_tree().paused = false

func _refresh_items(focus_item: String = "") -> void:
	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()

	empty_label.visible = player.inventory.is_empty()
	scroll.visible = not empty_label.visible
	var focused_button: Button
	for kind in [LOOT_TABLE.ItemKind.CONSUMABLE, LOOT_TABLE.ItemKind.EQUIPMENT, LOOT_TABLE.ItemKind.QUEST]:
		for item_name in player.inventory:
			var item := player.inventory[item_name]
			if item["kind"] == kind:
				var use_button := _add_item_row(item_name, item)
				if use_button:
					use_button.set_meta("inventory_item", item_name)
				if item_name == focus_item:
					focused_button = use_button

	if not focus_item.is_empty():
		if focused_button and not focused_button.disabled:
			focused_button.grab_focus()
		else:
			close_button.grab_focus()

func _add_item_row(item_name: String, item: Dictionary) -> Button:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", item_style)
	item_list.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.texture = item["icon"]
	icon.custom_minimum_size = Vector2(36, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 3)
	row.add_child(details)

	var title := Label.new()
	title.text = item_name
	title.add_theme_color_override("font_color", Color(0.98, 0.87, 0.66))
	title.add_theme_font_size_override("font_size", 14)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(title)

	var effects := Label.new()
	effects.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	effects.add_theme_font_size_override("font_size", 11)
	effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(effects)

	match item["kind"]:
		LOOT_TABLE.ItemKind.EQUIPMENT:
			var weapon_equipped := player.equipped_weapon == item_name
			effects.text = "ATK %+d" % item["attack"]
			if weapon_equipped:
				effects.text += "  ·  Terpasang" if player.active_playable_hero_id.is_empty() else "  ·  Terpasang untuk ksatria"
			if int(item["heal"]) > 0:
				effects.text += "  ·  Pulihkan hingga %d HP saat diambil" % item["heal"]
			return _add_action_button(row, "Lepas" if weapon_equipped else "Pasang", _toggle_weapon.bind(item_name))
		LOOT_TABLE.ItemKind.QUEST:
			effects.text = "Pakai di dekat portal boss"
			return _add_action_button(row, "Pakai", _use_boss_chip)
		LOOT_TABLE.ItemKind.CONSUMABLE:
			effects.text = "%d tersisa  ·  Pulihkan hingga %d HP" % [item["quantity"], item["heal"]]
			var use_button := _add_action_button(row, "Pakai", _use_consumable.bind(item_name))
			use_button.disabled = player.current_hp >= player.max_hp
			if use_button.disabled:
				use_button.tooltip_text = "HP sudah penuh"
			return use_button
	return null

func _add_action_button(row: HBoxContainer, action_text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = action_text
	button.custom_minimum_size = Vector2(58, 26)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 12)
	for style in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(style, open_button.get_theme_stylebox(style))
	button.pressed.connect(action)
	row.add_child(button)
	return button

func _toggle_weapon(item_name: String) -> void:
	player.toggle_weapon(item_name)

func _use_boss_chip() -> void:
	for area in player.interaction_zone.get_overlapping_areas():
		if area is LEVEL_PORTAL and area.require_equipment:
			if area.interact() != OK:
				_update_stats_label("Portal belum bisa dibuka.")
			return
	_update_stats_label("Dekati portal boss untuk memakai Chip NAND.")

func _use_consumable(item_name: String) -> void:
	var healed := player.use_consumable(item_name)
	if healed > 0:
		_update_stats_label("Pulih %d HP" % healed)

func _on_player_stats_changed(_hp: int, _max_hp: int, _atk: int, _defense: int) -> void:
	if not is_node_ready() or not overlay.visible:
		return
	var focused_control := get_viewport().gui_get_focus_owner()
	var focus_item := String(focused_control.get_meta("inventory_item", "")) if focused_control else ""
	_update_stats_label()
	_refresh_items(focus_item)

func _update_stats_label(feedback: String = "") -> void:
	stats_label.text = "HP %d/%d  ·  ATK %d  ·  DEF %d" % [player.current_hp, player.max_hp, player.attack_damage, player.defense_bonus]
	feedback_label.text = feedback
