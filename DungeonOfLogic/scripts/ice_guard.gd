extends LogicEnemy
class_name IceGuard

enum GuardState { IDLE, CHASE, ATTACK }

@export var idle_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/penjaga_gerbang.png")
@export var movement_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/jalan_kanan_kiri1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/jalan_kanan_kiri2.png")
]
@export var attack_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/serangan1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/serangan2.png")
]
@export var attack_range: float = 28.0
@export var attack_interval: float = 1.0
@export var attack_animation_duration: float = 0.42
@export var attack_damage_progress: float = 0.5
@export var movement_animation_fps: float = 6.0
@export var movement_faces_left: bool = true
@export var attack_faces_left: bool = false
@export var display_height: float = 44.0

var guard_state: GuardState = GuardState.IDLE
var animation_time: float = 0.0
var attack_time: float = 0.0
var attack_damage_applied: bool = false
var facing_left: bool = false
var idle_scale: float = 0.1
var action_scale: float = 0.39


func _ready() -> void:
	super._ready()
	if idle_frame != null and idle_frame.get_height() > 0:
		idle_scale = display_height / float(idle_frame.get_height())
	var ref_h: float = 0.0
	for frame in movement_frames:
		if frame != null:
			ref_h = maxf(ref_h, float(frame.get_height()))
	if ref_h > 0.0:
		action_scale = display_height / ref_h
	_set_frame(idle_frame, facing_left, false, false)


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_time += delta
	if attack_cooldown > 0.0:
		attack_cooldown = maxf(0.0, attack_cooldown - delta)

	if not is_activated:
		velocity = Vector2.ZERO
		guard_state = GuardState.IDLE
		_set_frame(idle_frame, facing_left, false, false)
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		velocity = Vector2.ZERO
		guard_state = GuardState.IDLE
		_set_frame(idle_frame, facing_left, false, false)
		return

	if guard_state == GuardState.ATTACK:
		_update_attack(delta, player)
		return

	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range:
		velocity = Vector2.ZERO
		facing_left = player.global_position.x < global_position.x
		if attack_cooldown <= 0.0:
			_begin_attack(player)
		else:
			guard_state = GuardState.IDLE
			if not movement_frames.is_empty():
				_set_frame(movement_frames[0], facing_left, false, true)
			else:
				_set_frame(idle_frame, facing_left, false, false)
	elif dist < 150.0:
		guard_state = GuardState.CHASE
		var dir := (player.global_position - global_position).normalized()
		velocity = dir * move_speed
		move_and_slide()
		if absf(dir.x) > 0.05:
			facing_left = dir.x < 0.0
		if not movement_frames.is_empty():
			var idx := int(animation_time * movement_animation_fps) % movement_frames.size()
			_set_frame(movement_frames[idx], facing_left, false, true)
		else:
			_set_frame(idle_frame, facing_left, false, false)
	else:
		velocity = Vector2.ZERO
		guard_state = GuardState.IDLE
		_set_frame(idle_frame, facing_left, false, false)


func _begin_attack(player: Node2D) -> void:
	guard_state = GuardState.ATTACK
	attack_time = 0.0
	attack_cooldown = attack_interval
	attack_damage_applied = false
	velocity = Vector2.ZERO
	facing_left = player.global_position.x < global_position.x
	if not attack_frames.is_empty():
		_set_frame(attack_frames[0], facing_left, true, false)


func _update_attack(delta: float, player: Node2D) -> void:
	attack_time += delta
	var progress := minf(attack_time / maxf(attack_animation_duration, 0.05), 1.0)
	if not attack_frames.is_empty():
		var idx := mini(int(progress * attack_frames.size()), attack_frames.size() - 1)
		_set_frame(attack_frames[idx], facing_left, true, false)

	if not attack_damage_applied and progress >= attack_damage_progress:
		attack_damage_applied = true
		if is_instance_valid(player) \
				and global_position.distance_to(player.global_position) <= attack_range + 6.0 \
				and player.has_method("take_damage"):
			player.take_damage(contact_damage)

	if progress >= 1.0:
		guard_state = GuardState.CHASE
		if not movement_frames.is_empty():
			_set_frame(movement_frames[0], facing_left, false, true)
		else:
			_set_frame(idle_frame, facing_left, false, false)


func _set_frame(frame: Texture2D, face_left: bool, is_attack: bool = false, is_movement: bool = false) -> void:
	if frame == null or sprite == null:
		return
	sprite.texture = frame
	var target_scale := action_scale if (is_attack or is_movement) else idle_scale
	var new_scale := Vector2.ONE * target_scale
	if not sprite.scale.is_equal_approx(new_scale):
		sprite.scale = new_scale
		sprite.reset_physics_interpolation()
	if is_attack:
		sprite.flip_h = not face_left if attack_faces_left else face_left
	elif is_movement:
		sprite.flip_h = not face_left if movement_faces_left else face_left
	else:
		sprite.flip_h = face_left
