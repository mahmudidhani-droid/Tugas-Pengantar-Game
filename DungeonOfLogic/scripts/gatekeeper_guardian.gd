extends LogicEnemy
class_name GatekeeperGuardian

enum GuardianState { WAITING, APPROACHING, ATTACKING, RETURNING }

@export var idle_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/tampilan_penjaga_gerbang1.png")
@export var movement_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/jalan_kanan_kiri1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/jalan_kanan_kiri2.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/jalan_kanan_kiri3.png")
]
@export var attack_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/serangan_penjaga1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/serangan_penjaga2.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/monter_penjaga/serangan_penjaga3.png")
]
@export_range(16.0, 80.0, 1.0) var attack_range: float = 30.0
@export_range(1.0, 16.0, 0.5) var movement_animation_fps: float = 8.0
@export_range(0.1, 2.0, 0.05) var attack_animation_duration: float = 0.45
@export_range(0.1, 0.95, 0.05) var attack_damage_progress: float = 0.65
@export_range(24.0, 72.0, 1.0) var display_height: float = 48.0

var guardian_state: GuardianState = GuardianState.WAITING
var home_position: Vector2
var target_player: Node2D
var animation_time: float = 0.0
var attack_time: float = 0.0
var attack_damage_applied: bool = false

@onready var detection_area: Area2D = $DetectionArea

func _ready() -> void:
	home_position = global_position
	if activation_area == null:
		activation_area = detection_area
	super._ready()
	is_activated = false
	detection_area.body_entered.connect(_on_guardian_area_body_entered)
	detection_area.body_exited.connect(_on_guardian_area_body_exited)
	_set_frame(idle_frame)

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_time += delta
	detection_area.global_position = home_position

	match guardian_state:
		GuardianState.WAITING:
			velocity = Vector2.ZERO
			_set_frame(idle_frame)
		GuardianState.APPROACHING:
			if not is_instance_valid(target_player):
				_begin_return()
			else:
				var distance := global_position.distance_to(target_player.global_position)
				if distance <= attack_range:
					_begin_attack()
				else:
					_move_toward(target_player.global_position)
		GuardianState.ATTACKING:
			_update_attack(delta)
		GuardianState.RETURNING:
			_move_toward(home_position)
			if global_position.distance_to(home_position) <= 2.0:
				global_position = home_position
				velocity = Vector2.ZERO
				is_activated = false
				guardian_state = GuardianState.WAITING
				_set_frame(idle_frame)

	detection_area.global_position = home_position

func _on_guardian_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_player = body
		is_activated = true
		guardian_state = GuardianState.APPROACHING

func _on_guardian_area_body_exited(body: Node2D) -> void:
	if body == target_player:
		target_player = null
		is_activated = false
		_begin_return()

func _begin_attack() -> void:
	guardian_state = GuardianState.ATTACKING
	attack_time = 0.0
	attack_damage_applied = false
	velocity = Vector2.ZERO
	if is_instance_valid(target_player):
		sprite.flip_h = target_player.global_position.x < global_position.x
	_set_frame(attack_frames[0])

func _update_attack(delta: float) -> void:
	attack_time += delta
	var progress := minf(attack_time / attack_animation_duration, 1.0)
	var frame_index := mini(int(progress * attack_frames.size()), attack_frames.size() - 1)
	_set_frame(attack_frames[frame_index])

	if not attack_damage_applied and progress >= attack_damage_progress:
		attack_damage_applied = true
		if is_instance_valid(target_player) \
				and global_position.distance_to(target_player.global_position) <= attack_range + 4.0 \
				and target_player.has_method("take_damage"):
			target_player.take_damage(contact_damage)

	if progress >= 1.0:
		if is_instance_valid(target_player) \
				and global_position.distance_to(target_player.global_position) <= attack_range + 4.0:
			attack_time = 0.0
			attack_damage_applied = false
			_set_frame(attack_frames[0])
		else:
			guardian_state = GuardianState.APPROACHING if is_instance_valid(target_player) else GuardianState.RETURNING

func _begin_return() -> void:
	if guardian_state != GuardianState.WAITING:
		guardian_state = GuardianState.RETURNING

func _move_toward(destination: Vector2) -> void:
	var direction := global_position.direction_to(destination)
	velocity = direction * move_speed
	move_and_slide()
	detection_area.global_position = home_position
	if not is_zero_approx(direction.x):
		sprite.flip_h = direction.x < 0.0
	var frame_index := int(animation_time * movement_animation_fps) % movement_frames.size()
	_set_frame(movement_frames[frame_index])

func _set_frame(frame: Texture2D) -> void:
	if frame == null:
		return
	sprite.texture = frame
	sprite.scale = Vector2.ONE * (display_height / float(frame.get_height()))
