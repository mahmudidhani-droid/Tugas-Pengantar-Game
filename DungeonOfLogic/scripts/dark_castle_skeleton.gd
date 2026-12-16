extends CharacterBody2D
class_name DarkCastleSkeleton

enum SkeletonState { CHASE, ATTACK }

@export var display_name: String = "SKELETON"
@export var max_hp: int = 50
@export var contact_damage: int = 10
@export var move_speed: float = 46.0
@export var attack_range: float = 26.0
@export var attack_cooldown_duration: float = 0.5
@export var attack_animation_duration: float = 0.22
@export var movement_animation_fps: float = 7.0
@export var display_height: float = 34.0
@export var repath_interval: float = 0.25

@export var idle_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/tampilan1.png")
@export var movement_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/jalan_kanan_kiri1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/jalan_kanan_kiri2.png"),
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/jalan_kanan_kiri3.png")
]
@export var attack_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/serangan1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/serangan2.png"),
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/sekaleton/serangan3.png")
]

var current_hp: int = 50
var is_defeated: bool = false
var state: SkeletonState = SkeletonState.CHASE
var animation_time: float = 0.0
var attack_time: float = 0.0
var attack_cooldown: float = 0.0
var next_attack_index: int = 0
var active_attack_index: int = 0
var attack_hit_applied: bool = false
var facing_left: bool = false
var fixed_scale: float = 0.3778

var nav_provider: Node = null
var current_path: PackedVector2Array = PackedVector2Array()
var path_index: int = 0
var repath_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel


func _ready() -> void:
	current_hp = max_hp
	if idle_frame != null and idle_frame.get_height() > 0:
		fixed_scale = display_height / float(idle_frame.get_height())
	sprite.scale = Vector2.ONE * fixed_scale
	sprite.reset_physics_interpolation()
	_set_frame(idle_frame, facing_left)
	_update_status()


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_time += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	repath_timer = maxf(0.0, repath_timer - delta)

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		velocity = Vector2.ZERO
		_set_frame(idle_frame, facing_left)
		return

	if state == SkeletonState.ATTACK:
		_update_attack(delta, player)
		return

	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range:
		velocity = Vector2.ZERO
		facing_left = player.global_position.x < global_position.x
		if attack_cooldown <= 0.0:
			_begin_attack(player)
		else:
			_set_frame(idle_frame, facing_left)
		return

	var next_target := _get_navigation_target(player.global_position)
	var dir := global_position.direction_to(next_target)
	velocity = dir * move_speed
	move_and_slide()

	if absf(dir.x) > 0.05:
		facing_left = dir.x < 0.0
	if not movement_frames.is_empty():
		var idx := int(animation_time * movement_animation_fps) % movement_frames.size()
		_set_frame(movement_frames[idx], facing_left)
	else:
		_set_frame(idle_frame, facing_left)


func _get_navigation_target(goal: Vector2) -> Vector2:
	if nav_provider == null and get_parent() != null:
		nav_provider = get_parent().get_node_or_null("SkeletonSpawner")

	if nav_provider == null or not nav_provider.has_method("find_path"):
		return goal

	if repath_timer <= 0.0 or path_index >= current_path.size():
		repath_timer = repath_interval
		current_path = nav_provider.call("find_path", global_position, goal)
		path_index = 0

	while path_index < current_path.size() and global_position.distance_to(current_path[path_index]) <= 6.0:
		path_index += 1

	if path_index < current_path.size():
		return current_path[path_index]
	return goal


func _begin_attack(player: Node2D) -> void:
	state = SkeletonState.ATTACK
	attack_time = 0.0
	attack_hit_applied = false
	active_attack_index = next_attack_index
	if not attack_frames.is_empty():
		next_attack_index = (next_attack_index + 1) % attack_frames.size()
		_set_frame(attack_frames[active_attack_index], player.global_position.x < global_position.x)


func _update_attack(delta: float, player: Node2D) -> void:
	attack_time += delta
	var progress := minf(attack_time / maxf(attack_animation_duration, 0.05), 1.0)
	if not attack_frames.is_empty():
		_set_frame(attack_frames[active_attack_index], facing_left)

	if not attack_hit_applied and progress >= 0.45:
		attack_hit_applied = true
		if is_instance_valid(player) \
				and global_position.distance_to(player.global_position) <= attack_range + 6.0 \
				and player.has_method("take_damage"):
			player.take_damage(contact_damage)

	if progress >= 1.0:
		attack_cooldown = attack_cooldown_duration
		state = SkeletonState.CHASE
		_set_frame(idle_frame, facing_left)


func _set_frame(frame: Texture2D, face_left: bool) -> void:
	if frame == null or sprite == null:
		return
	sprite.texture = frame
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
