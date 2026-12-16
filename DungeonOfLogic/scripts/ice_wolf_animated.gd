extends CharacterBody2D
class_name IceWolfAnimated

enum WolfState { PATROL, CHASE, LEAP, ATTACK_1, ATTACK_2 }

@export var max_hp: int = 100
@export var move_speed: float = 32.0
@export var contact_damage: int = 10
@export var notice_range: float = 120.0
@export var attack_range: float = 32.0
@export var attack_cooldown_duration: float = 1.0
@export var patrol_min_x: float = 0.0
@export var patrol_max_x: float = 640.0
@export var patrol_direction: float = 1.0
@export var display_name: String = "SERIGALA ES"

@export var idle_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/serigala_es.png")
@export var movement_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/jalan_kanan_kiri1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/jalan_kanan_kiri2.png")
]
@export var leap_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/lompat.png")
@export var attack1_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/serangan1.png")
@export var attack2_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/serangan2.png")

@export var leap_trigger_min_distance: float = 36.0
@export var leap_trigger_max_distance: float = 78.0
@export var leap_duration: float = 0.24
@export var leap_arc_height: float = 14.0
@export var attack_animation_duration: float = 0.35
@export var movement_animation_fps: float = 7.0
@export var display_height: float = 30.0

var current_hp: int = 100
var attack_cooldown: float = 0.0
var is_defeated: bool = false
var wolf_state: WolfState = WolfState.PATROL
var has_attacked_in_engagement: bool = false
var engaged_from_far: bool = false

var animation_time: float = 0.0
var state_time: float = 0.0
var attack_damage_applied: bool = false
var leap_start_pos: Vector2
var leap_target_pos: Vector2
var base_sprite_pos: Vector2
var idle_scale: float = 0.11583
var sheet_scale: float = 0.25862

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel


func _ready() -> void:
	current_hp = max_hp
	patrol_direction = signf(patrol_direction)
	if patrol_direction == 0.0:
		patrol_direction = 1.0
	base_sprite_pos = sprite.position
	if idle_frame != null and idle_frame.get_height() > 0:
		idle_scale = display_height / float(idle_frame.get_height())
	var ref_h: float = 0.0
	for frame in movement_frames:
		if frame != null:
			ref_h = maxf(ref_h, float(frame.get_height()))
	if ref_h > 0.0:
		sheet_scale = display_height / ref_h
	_set_frame(idle_frame, patrol_direction < 0.0)
	_update_status()


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_time += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D

	match wolf_state:
		WolfState.LEAP:
			_update_leap(delta, player)
			return
		WolfState.ATTACK_1:
			_update_attack(delta, player, attack1_frame)
			return
		WolfState.ATTACK_2:
			_update_attack(delta, player, attack2_frame)
			return

	var dist := INF
	var is_chasing := false
	if player != null:
		dist = global_position.distance_to(player.global_position)
		is_chasing = dist <= notice_range

	if not is_chasing:
		wolf_state = WolfState.PATROL
		has_attacked_in_engagement = false
		engaged_from_far = false
		_patrol_step()
		return

	# Track whether player entered area from far away (eligible for leap + attack2 opener)
	if not has_attacked_in_engagement and dist > attack_range:
		engaged_from_far = true

	wolf_state = WolfState.CHASE

	# Close range: always use attack 1 (serangan1)
	if dist <= attack_range:
		velocity = Vector2.ZERO
		var face_left := player.global_position.x < global_position.x
		patrol_direction = -1.0 if face_left else 1.0
		if attack_cooldown <= 0.0:
			_begin_attack(WolfState.ATTACK_1, player)
		else:
			if not movement_frames.is_empty():
				_set_frame(movement_frames[0], face_left)
			else:
				_set_frame(idle_frame, face_left)
		return

	# Far approach opener: walk toward player, then leap (lompat) -> attack 2 (serangan2)
	if engaged_from_far and not has_attacked_in_engagement \
			and dist >= leap_trigger_min_distance and dist <= leap_trigger_max_distance \
			and attack_cooldown <= 0.0:
		_begin_leap(player)
		return

	# Walk toward player within patrol bounds
	var target_x := clampf(player.global_position.x, patrol_min_x, patrol_max_x)
	var horizontal_distance := target_x - global_position.x
	var move_direction := signf(horizontal_distance) if absf(horizontal_distance) > 4.0 else 0.0
	if move_direction != 0.0:
		patrol_direction = move_direction
	else:
		patrol_direction = -1.0 if player.global_position.x < global_position.x else 1.0

	velocity = Vector2(move_direction * move_speed, 0.0)
	move_and_slide()
	global_position.x = clampf(global_position.x, patrol_min_x, patrol_max_x)

	if move_direction != 0.0 and not movement_frames.is_empty():
		var idx := int(animation_time * movement_animation_fps) % movement_frames.size()
		_set_frame(movement_frames[idx], patrol_direction < 0.0)
	else:
		_set_frame(idle_frame, patrol_direction < 0.0)


func _patrol_step() -> void:
	velocity = Vector2(patrol_direction * move_speed, 0.0)
	move_and_slide()

	if global_position.x <= patrol_min_x:
		global_position.x = patrol_min_x
		patrol_direction = 1.0
	elif global_position.x >= patrol_max_x:
		global_position.x = patrol_max_x
		patrol_direction = -1.0

	if not movement_frames.is_empty():
		var idx := int(animation_time * movement_animation_fps) % movement_frames.size()
		_set_frame(movement_frames[idx], patrol_direction < 0.0)
	else:
		_set_frame(idle_frame, patrol_direction < 0.0)


func _begin_leap(player: Node2D) -> void:
	wolf_state = WolfState.LEAP
	state_time = 0.0
	velocity = Vector2.ZERO
	leap_start_pos = global_position
	var face_left := player.global_position.x < global_position.x
	patrol_direction = -1.0 if face_left else 1.0
	var landing_x := clampf(player.global_position.x + (16.0 if face_left else -16.0), patrol_min_x, patrol_max_x)
	leap_target_pos = Vector2(landing_x, global_position.y)
	_set_frame(leap_frame, face_left)


func _update_leap(delta: float, player: Node2D) -> void:
	state_time += delta
	var t := minf(state_time / maxf(leap_duration, 0.05), 1.0)
	global_position = leap_start_pos.lerp(leap_target_pos, t)
	sprite.position = base_sprite_pos + Vector2(0.0, -sin(t * PI) * leap_arc_height)
	_set_frame(leap_frame, patrol_direction < 0.0)

	if t >= 1.0:
		sprite.position = base_sprite_pos
		_begin_attack(WolfState.ATTACK_2, player)


func _begin_attack(attack_type: WolfState, player: Node2D) -> void:
	wolf_state = attack_type
	state_time = 0.0
	attack_cooldown = attack_cooldown_duration
	attack_damage_applied = false
	has_attacked_in_engagement = true
	engaged_from_far = false
	velocity = Vector2.ZERO
	if is_instance_valid(player):
		patrol_direction = -1.0 if player.global_position.x < global_position.x else 1.0
	var frame := attack2_frame if attack_type == WolfState.ATTACK_2 else attack1_frame
	_set_frame(frame, patrol_direction < 0.0)


func _update_attack(delta: float, player: Node2D, frame: Texture2D) -> void:
	state_time += delta
	var progress := minf(state_time / maxf(attack_animation_duration, 0.05), 1.0)
	_set_frame(frame, patrol_direction < 0.0)

	if not attack_damage_applied and progress >= 0.4:
		attack_damage_applied = true
		var hit_reach := attack_range + (14.0 if wolf_state == WolfState.ATTACK_2 else 6.0)
		if is_instance_valid(player) \
				and global_position.distance_to(player.global_position) <= hit_reach \
				and player.has_method("take_damage"):
			player.take_damage(contact_damage)

	if progress >= 1.0:
		wolf_state = WolfState.CHASE
		if not movement_frames.is_empty():
			_set_frame(movement_frames[0], patrol_direction < 0.0)
		else:
			_set_frame(idle_frame, patrol_direction < 0.0)


func _set_frame(frame: Texture2D, face_left: bool) -> void:
	if frame == null or sprite == null:
		return
	sprite.texture = frame
	var target_scale := idle_scale if frame == idle_frame else sheet_scale
	var new_scale := Vector2.ONE * target_scale
	if not sprite.scale.is_equal_approx(new_scale):
		sprite.scale = new_scale
		sprite.reset_physics_interpolation()
	sprite.flip_h = face_left


func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0:
		return

	current_hp = maxi(0, current_hp - amount)
	_update_status()
	if current_hp > 0:
		sprite.modulate = Color(1.0, 0.35, 0.35)
		await get_tree().create_timer(0.15).timeout
		if not is_defeated and is_instance_valid(sprite):
			sprite.modulate = Color.WHITE
		return

	is_defeated = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	queue_free()


func _update_status() -> void:
	if status_label:
		status_label.text = "[%s]\nHP: %d/%d" % [display_name, current_hp, max_hp]
