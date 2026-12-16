extends CharacterBody2D
class_name VolcanicMonster

enum MonsterState { IDLE, ROAM, CHASE, ATTACK, RETURN }

@export var display_name: String = "MONSTER LAVA"
@export var max_hp: int = 80
@export var contact_damage: int = 10
@export var move_speed: float = 42.0
@export var attack_range: float = 28.0
@export var attack_interval: float = 1.0
@export var attack_animation_duration: float = 0.42
@export var attack_damage_progress: float = 0.5
@export var display_height: float = 36.0
@export var drop_loot_on_defeat: bool = false

@export var idle_frame: Texture2D
@export var movement_frames: Array[Texture2D] = []
@export var attack_frames: Array[Texture2D] = []
@export var movement_faces_left: bool = false
@export var attack_faces_left: bool = false
@export var movement_animation_fps: float = 6.0

@export var roam_freely: bool = false
@export var roam_bounds: Rect2 = Rect2()
@export var roam_pause_duration: float = 0.9

var current_hp: int = 80
var state: MonsterState = MonsterState.IDLE
var home_position: Vector2
var target_player: Node2D
var player_in_area: bool = false
var is_defeated: bool = false

var animation_time: float = 0.0
var attack_time: float = 0.0
var attack_cooldown: float = 0.0
var attack_damage_applied: bool = false
var facing_left: bool = false
var roam_target: Vector2
var roam_pause_timer: float = 0.0

var loot_scene: PackedScene = preload("res://scenes/loot_item.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel
@onready var detection_area: Area2D = $DetectionArea


func _ready() -> void:
	current_hp = max_hp
	home_position = global_position
	if roam_freely and not roam_bounds.has_area():
		roam_bounds = Rect2(home_position - Vector2(60.0, 40.0), Vector2(120.0, 80.0))

	if detection_area:
		detection_area.body_entered.connect(_on_detection_area_body_entered)
		detection_area.body_exited.connect(_on_detection_area_body_exited)

	if roam_freely:
		state = MonsterState.ROAM
		_pick_next_roam_target()
	else:
		state = MonsterState.IDLE

	_set_frame(idle_frame, facing_left, false)
	_update_status()


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_time += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)

	if detection_area:
		detection_area.global_position = home_position

	match state:
		MonsterState.IDLE:
			velocity = Vector2.ZERO
			_set_frame(idle_frame, facing_left, false)
			if _has_valid_target():
				state = MonsterState.CHASE
		MonsterState.ROAM:
			_update_roam(delta)
			if _has_valid_target():
				state = MonsterState.CHASE
		MonsterState.CHASE:
			if not _has_valid_target():
				_begin_return_or_roam()
			else:
				var dist := global_position.distance_to(target_player.global_position)
				if dist <= attack_range:
					velocity = Vector2.ZERO
					facing_left = target_player.global_position.x < global_position.x
					if attack_cooldown <= 0.0:
						_begin_attack()
					else:
						_set_frame(idle_frame, facing_left, false)
				else:
					var dest := target_player.global_position
					if roam_bounds.has_area():
						dest = _clamp_to_bounds(dest)
					_move_toward(dest)
		MonsterState.ATTACK:
			_update_attack(delta)
		MonsterState.RETURN:
			if _has_valid_target():
				state = MonsterState.CHASE
			else:
				_move_toward(home_position)
				if global_position.distance_to(home_position) <= 3.0:
					global_position = home_position
					velocity = Vector2.ZERO
					state = MonsterState.IDLE
					_set_frame(idle_frame, facing_left, false)

	if detection_area:
		detection_area.global_position = home_position


func _update_roam(delta: float) -> void:
	if roam_pause_timer > 0.0:
		roam_pause_timer -= delta
		velocity = Vector2.ZERO
		_set_frame(idle_frame, facing_left, false)
		if roam_pause_timer <= 0.0:
			_pick_next_roam_target()
		return

	_move_toward(roam_target)
	if global_position.distance_to(roam_target) <= 4.0:
		velocity = Vector2.ZERO
		roam_pause_timer = roam_pause_duration
		_set_frame(idle_frame, facing_left, false)


func _pick_next_roam_target() -> void:
	if not roam_bounds.has_area():
		roam_target = home_position
		return
	var rx := randf_range(roam_bounds.position.x, roam_bounds.end.x)
	var ry := randf_range(roam_bounds.position.y, roam_bounds.end.y)
	roam_target = Vector2(rx, ry)


func _begin_attack() -> void:
	state = MonsterState.ATTACK
	attack_time = 0.0
	attack_cooldown = attack_interval
	attack_damage_applied = false
	velocity = Vector2.ZERO
	if is_instance_valid(target_player):
		facing_left = target_player.global_position.x < global_position.x
	if not attack_frames.is_empty():
		_set_frame(attack_frames[0], facing_left, true)


func _update_attack(delta: float) -> void:
	attack_time += delta
	var progress := minf(attack_time / maxf(attack_animation_duration, 0.05), 1.0)
	if not attack_frames.is_empty():
		var frame_index := mini(int(progress * attack_frames.size()), attack_frames.size() - 1)
		_set_frame(attack_frames[frame_index], facing_left, true)

	if not attack_damage_applied and progress >= attack_damage_progress:
		attack_damage_applied = true
		if is_instance_valid(target_player) \
				and global_position.distance_to(target_player.global_position) <= attack_range + 6.0 \
				and target_player.has_method("take_damage"):
			target_player.take_damage(contact_damage)

	if progress >= 1.0:
		if _has_valid_target():
			state = MonsterState.CHASE
			_set_frame(idle_frame, facing_left, false)
		else:
			_begin_return_or_roam()


func _begin_return_or_roam() -> void:
	if roam_freely:
		state = MonsterState.ROAM
		_pick_next_roam_target()
	else:
		state = MonsterState.RETURN


func _move_toward(destination: Vector2) -> void:
	var direction := global_position.direction_to(destination)
	velocity = direction * move_speed
	move_and_slide()
	if roam_bounds.has_area():
		global_position = _clamp_to_bounds(global_position)
	if absf(direction.x) > 0.05:
		facing_left = direction.x < 0.0
	if not movement_frames.is_empty():
		var frame_index := int(animation_time * movement_animation_fps) % movement_frames.size()
		_set_frame(movement_frames[frame_index], facing_left, false, true)
	else:
		_set_frame(idle_frame, facing_left, false)


func _clamp_to_bounds(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, roam_bounds.position.x, roam_bounds.end.x),
		clampf(pos.y, roam_bounds.position.y, roam_bounds.end.y)
	)


func _set_frame(frame: Texture2D, face_left: bool, is_attack: bool, is_movement: bool = false) -> void:
	if frame == null:
		return
	sprite.texture = frame
	var new_scale := Vector2.ONE * (display_height / float(frame.get_height()))
	if not sprite.scale.is_equal_approx(new_scale):
		sprite.scale = new_scale
		sprite.reset_physics_interpolation()
	if is_attack:
		sprite.flip_h = not face_left if attack_faces_left else face_left
	elif is_movement:
		sprite.flip_h = not face_left if movement_faces_left else face_left
	else:
		sprite.flip_h = face_left


func _has_valid_target() -> bool:
	return player_in_area and is_instance_valid(target_player)


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_player = body
		player_in_area = true


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == target_player:
		player_in_area = false
		target_player = null


func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0:
		return

	current_hp = maxi(0, current_hp - amount)
	_update_status()
	if current_hp > 0:
		sprite.modulate = Color(1.0, 0.3, 0.3)
		await get_tree().create_timer(0.15).timeout
		if not is_defeated and is_instance_valid(sprite):
			sprite.modulate = Color.WHITE
		return

	is_defeated = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	if drop_loot_on_defeat:
		_spawn_loot()
	queue_free()


func _spawn_loot() -> void:
	if loot_scene and get_parent():
		var loot := loot_scene.instantiate() as Node2D
		loot.position = position
		get_parent().call_deferred("add_child", loot)


func _update_status() -> void:
	if status_label:
		status_label.text = "[%s]\nHP: %d/%d" % [display_name, current_hp, max_hp]
