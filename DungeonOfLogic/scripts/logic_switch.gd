extends Area2D
class_name LogicSwitch

signal state_changed(new_state: bool)
signal quiz_requested(switch: Node, question: Dictionary)

@export var switch_name: String = "Input"
@export var is_active: bool = false
@export var state_label_vertical_offset: float = -32.0
@export var interaction_hint_offset_x: float = 0.0
@export var show_switch_visual: bool = true
@export var show_state_label: bool = true
@export var dim_crystal_when_inactive: bool = false
@export var crystal_dim_radius: float = 24.0
@export var crystal_dim_size: Vector2 = Vector2.ZERO
@export var crystal_dim_offset: Vector2 = Vector2.ZERO
@export var inactive_badge_offset: Vector2 = Vector2(1.4, -25.0)
@export var inactive_badge_blink_interval: float = 0.5
@export var use_quiz_mode: bool = false
## A value of zero uses the question bank's time limit for the level.
@export_range(0.0, 120.0, 1.0) var quiz_time_limit: float = 0.0
@export_range(1, 150, 1) var quiz_enemy_max_hp: int = 150
@export var enemy_scene: PackedScene = preload("res://scenes/logic_enemy.tscn")
@export_dir var asset_folder: String = "res://assets/Dungeon_of_Logic_Split_Sprites/01_Auto_Cutouts/14_Provided_AssetPack/03_Interaktif/"
@export var sprite_off_filename: String = "03_Interaktif_sprite_004.png"
@export var sprite_on_filename: String = "03_Interaktif_sprite_003.png"

var is_locked: bool = false
var quiz_passed: bool = false
var pending_question_id: String = ""
var guard_instance_id: int = 0
var wrong_answer_count: int = 0
var _badge_blink_timer: float = 0.0
var _badge_base_pos: Vector2 = Vector2(1.4, -25.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var state_label: Label = get_node_or_null("StateLabel")
@onready var crystal_dim_overlay: ColorRect = get_node_or_null("CrystalDimOverlay")
@onready var inactive_badge: Sprite2D = get_node_or_null("InactiveBadge")
@onready var interaction_hint: PanelContainer = $InteractionHint
@onready var hint_key: Label = $InteractionHint/Key

func _ready() -> void:
	add_to_group("logic_switch")
	if use_quiz_mode:
		is_active = false
	quiz_passed = is_active and not use_quiz_mode
	if state_label:
		state_label.offset_top = state_label_vertical_offset
		state_label.offset_bottom = state_label_vertical_offset + 23.0
		state_label.visible = show_state_label
	if crystal_dim_overlay:
		var half_size := crystal_dim_size if crystal_dim_size != Vector2.ZERO else Vector2(crystal_dim_radius, crystal_dim_radius)
		crystal_dim_overlay.offset_left = crystal_dim_offset.x - half_size.x
		crystal_dim_overlay.offset_top = crystal_dim_offset.y - half_size.y
		crystal_dim_overlay.offset_right = crystal_dim_offset.x + half_size.x
		crystal_dim_overlay.offset_bottom = crystal_dim_offset.y + half_size.y
	if inactive_badge:
		_badge_base_pos = inactive_badge_offset
		inactive_badge.position = _badge_base_pos
	update_visual()

func _process(delta: float) -> void:
	if inactive_badge == null:
		return
	if not dim_crystal_when_inactive or is_active:
		inactive_badge.visible = false
		return
	var half_period := maxf(inactive_badge_blink_interval, 0.05)
	_badge_blink_timer = fmod(_badge_blink_timer + delta, half_period * 2.0)
	var phase := _badge_blink_timer * PI / half_period
	var alpha := 0.5 + 0.5 * cos(phase)
	inactive_badge.visible = true
	inactive_badge.modulate = Color(1.0, 1.0, 1.0, alpha)
	inactive_badge.position = _badge_base_pos + Vector2(0.0, -1.5 * (1.0 - alpha))

func interact() -> void:
	if is_locked:
		_notify_player("SAKLAR TERKUNCI", "Kalahkan penjaga terlebih dahulu.")
		return

	if use_quiz_mode:
		if quiz_passed:
			_notify_player("KRISTAL SUDAH AKTIF", "%s sudah berhasil dijawab." % switch_name)
			return
		if not pending_question_id.is_empty():
			return
		var room := owner if owner != null else get_parent()
		var question := QuizDatabase.draw_for_room(room, self)
		if question.is_empty():
			_notify_player("SOAL HABIS", "Tidak ada soal baru tersisa untuk %s." % switch_name)
			return
		pending_question_id = String(question["id"])
		quiz_requested.emit(self, question)
		return

	set_input_state(not is_active)

func can_show_interaction_hint() -> bool:
	return not is_locked and pending_question_id.is_empty()

func set_interaction_hint(key_label: String) -> void:
	if key_label.is_empty():
		interaction_hint.hide()
		return
	hint_key.text = key_label
	interaction_hint.reset_size()
	var top := -32.0 if not show_state_label else minf(-32.0, state_label_vertical_offset - interaction_hint.size.y - 2.0)
	if get_global_transform_with_canvas().origin.y + top < 6.0:
		top = 18.0 if not show_state_label else maxf(18.0, state_label_vertical_offset + 23.0)
	interaction_hint.position = Vector2(interaction_hint_offset_x - interaction_hint.size.x * 0.5, top)
	interaction_hint.show()

func resolve_quiz(question_id: String, is_correct: bool) -> void:
	if question_id != pending_question_id or is_locked:
		return
	pending_question_id = ""

	if is_correct:
		quiz_passed = true
		var room := owner if owner != null else get_parent()
		QuizDatabase.mark_answered_for_room(room, question_id, self)
		set_input_state(true)
		_claim_crystal_reward()
		_notify_player("JAWABAN BENAR", "%s berhasil diaktifkan." % switch_name)
		return

	wrong_answer_count += 1
	is_locked = true
	if _spawn_guard():
		_notify_player("JAWABAN SALAH", "Penjaga muncul! Kalahkan untuk mencoba soal baru.")

func cancel_quiz(question_id: String) -> void:
	if question_id == pending_question_id:
		pending_question_id = ""

func _get_crystal_id() -> String:
	var scene_path := ""
	if get_tree() and get_tree().current_scene:
		scene_path = get_tree().current_scene.scene_file_path
	return "%s::%s" % [scene_path, name]

func _claim_crystal_reward() -> void:
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager and save_manager.has_method("claim_crystal_reward"):
		var reward := int(save_manager.claim_crystal_reward(_get_crystal_id(), wrong_answer_count))
		if reward > 0:
			_notify_player("REWARD KRISTAL", "+%d koin diperoleh!" % reward)

func set_input_state(active: bool) -> void:
	if is_active == active:
		return
	is_active = active
	update_visual()
	state_changed.emit(is_active)

func _spawn_guard() -> bool:
	if guard_instance_id != 0:
		return true
	if enemy_scene == null:
		is_locked = false
		push_error("Enemy Scene belum diatur pada saklar %s." % switch_name)
		return false

	var parent := get_parent()
	if parent == null:
		is_locked = false
		push_error("Saklar %s tidak memiliki parent untuk menambahkan penjaga." % switch_name)
		return false

	var guard := enemy_scene.instantiate() as LogicEnemy
	if guard == null:
		is_locked = false
		push_error("Enemy Scene saklar %s harus menggunakan LogicEnemy." % switch_name)
		return false

	guard.use_logic_shield = false
	guard.drop_loot_on_defeat = false
	guard.max_hp = quiz_enemy_max_hp
	guard.damage_per_hit = 0
	guard.switch_a = null
	guard.switch_b = null
	guard.tree_exited.connect(_on_guard_tree_exited.bind(guard.get_instance_id()), CONNECT_ONE_SHOT)
	parent.add_child(guard)
	var spawn_direction := 1.0 if global_position.x < 320.0 else -1.0
	guard.global_position = global_position + Vector2(30.0 * spawn_direction, 0.0)
	guard_instance_id = guard.get_instance_id()
	return true

func _on_guard_tree_exited(exited_instance_id: int) -> void:
	if exited_instance_id != guard_instance_id:
		return
	guard_instance_id = 0
	is_locked = false
	_notify_player("PENJAGA DIKALAHKAN", "Saklar terbuka kembali. Coba soal berikutnya.")

func _notify_player(title: String, message: String) -> void:
	if not is_inside_tree():
		return
	var scene_tree := get_tree()
	if scene_tree == null:
		return
	var player := scene_tree.get_first_node_in_group("player")
	if player and player.has_method("notify"):
		player.notify(title, message)

func update_visual() -> void:
	if sprite:
		sprite.visible = show_switch_visual
		var path_off := asset_folder.path_join(sprite_off_filename)
		var path_on := asset_folder.path_join(sprite_on_filename)
		var tex_off := load(path_off) as Texture2D
		var tex_on := load(path_on) as Texture2D
		if tex_off and tex_on:
			sprite.texture = tex_on if is_active else tex_off
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0.0, 0.0, 29.0, 38.0)
		if dim_crystal_when_inactive and not is_active:
			sprite.modulate = Color(0.45, 0.45, 0.48, 1.0)
		else:
			sprite.modulate = Color.WHITE

	if crystal_dim_overlay:
		crystal_dim_overlay.visible = dim_crystal_when_inactive and not show_switch_visual and not is_active

	if inactive_badge:
		if dim_crystal_when_inactive and not is_active:
			_badge_blink_timer = 0.0
			inactive_badge.visible = true
			inactive_badge.modulate = Color(1.0, 1.0, 1.0, 1.0)
			inactive_badge.position = _badge_base_pos
		else:
			inactive_badge.visible = false
			inactive_badge.modulate = Color(1.0, 1.0, 1.0, 0.0)

	if state_label:
		state_label.visible = show_state_label
		var bit_value := "1 (ON)" if is_active else "0 (OFF)"
		state_label.text = "%s: %s" % [switch_name, bit_value]
