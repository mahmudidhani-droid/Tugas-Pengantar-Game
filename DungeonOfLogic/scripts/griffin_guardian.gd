extends CharacterBody2D
class_name GriffinGuardian

enum GuardianState { IDLE, CHASE, ATTACK, RETURN, DEFEATED }
enum AttackStep { JUMP, SLASH }

const IDLE_FRAMES := [
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin2.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin3.png")
]
const MOVE_FRAMES := [
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin4.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin5.png"),
	preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/grifin6.png")
]
const JUMP_ATTACK := preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/serangan_grifin1.png")
const SLASH_ATTACK := preload("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/monster_penjaga_gerbang/grifin/serangan_grifin2.png")

@export var max_hp: int = 200
@export var damage_per_hit: int = 15
@export var notice_radius: float = 40.0
@export var move_speed: float = 48.0
@export var attack_range: float = 30.0
@export var attack_duration: float = 0.42
@export var attack_cooldown_duration: float = 0.18

var current_hp: int = 200
var state: GuardianState = GuardianState.IDLE
var home_position: Vector2
var target_player: Node2D
var next_attack_step: AttackStep = AttackStep.JUMP
var current_attack_step: AttackStep = AttackStep.JUMP
var attack_elapsed: float = 0.0
var attack_cooldown: float = 0.0
var animation_elapsed: float = 0.0
var attack_hit_applied: bool = false
var is_defeated: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel
@onready var detection_area: Area2D = $DetectionArea
@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var default_sprite_position: Vector2 = sprite.position

func _ready() -> void:
	current_hp = max_hp
	home_position = global_position
	var notice_shape := detection_shape.shape as CircleShape2D
	if notice_shape:
		notice_shape.radius = notice_radius
	detection_area.body_entered.connect(_on_activation_area_body_entered)
	detection_area.body_exited.connect(_on_activation_area_body_exited)
	_update_status()
	_update_animation()

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	animation_elapsed += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	detection_area.global_position = home_position

	match state:
		GuardianState.IDLE:
			velocity = Vector2.ZERO
			if _target_is_in_area():
				state = GuardianState.CHASE
		GuardianState.CHASE:
			if not _target_is_in_area():
				_begin_return()
			else:
				var distance_to_player := global_position.distance_to(target_player.global_position)
				if distance_to_player <= attack_range and attack_cooldown <= 0.0:
					_begin_attack()
				else:
					_move_toward(target_player.global_position)
		GuardianState.ATTACK:
			_process_attack(delta)
		GuardianState.RETURN:
			if _target_is_in_area():
				state = GuardianState.CHASE
			elif global_position.distance_to(home_position) <= 2.0:
				global_position = home_position
				velocity = Vector2.ZERO
				state = GuardianState.IDLE
			else:
				_move_toward(home_position)

	_update_animation()

func _move_toward(destination: Vector2) -> void:
	var direction := destination - global_position
	if direction.length_squared() <= 0.0001:
		velocity = Vector2.ZERO
		return
	velocity = direction.normalized() * move_speed
	if absf(direction.x) > 0.1:
		sprite.flip_h = direction.x < 0.0
	move_and_slide()

func _begin_attack() -> void:
	state = GuardianState.ATTACK
	current_attack_step = next_attack_step
	next_attack_step = AttackStep.SLASH if next_attack_step == AttackStep.JUMP else AttackStep.JUMP
	attack_elapsed = 0.0
	attack_hit_applied = false
	velocity = Vector2.ZERO
	sprite.texture = JUMP_ATTACK if current_attack_step == AttackStep.JUMP else SLASH_ATTACK
	if target_player and absf(target_player.global_position.x - global_position.x) > 0.1:
		sprite.flip_h = target_player.global_position.x < global_position.x

func _process_attack(delta: float) -> void:
	attack_elapsed += delta
	var progress := clampf(attack_elapsed / maxf(attack_duration, 0.01), 0.0, 1.0)
	if current_attack_step == AttackStep.JUMP:
		sprite.position.y = default_sprite_position.y - sin(progress * PI) * 13.0
	else:
		sprite.position.y = default_sprite_position.y - sin(progress * PI) * 4.0
		if not attack_hit_applied and progress >= 0.55:
			attack_hit_applied = true
			if _target_is_in_area() and global_position.distance_to(target_player.global_position) <= attack_range + 12.0:
				if target_player.has_method("take_damage"):
					target_player.call("take_damage", damage_per_hit)

	if progress < 1.0:
		return

	sprite.position = default_sprite_position
	attack_cooldown = attack_cooldown_duration
	if _target_is_in_area():
		state = GuardianState.CHASE
	else:
		_begin_return()

func _begin_return() -> void:
	target_player = null
	if state != GuardianState.DEFEATED:
		state = GuardianState.RETURN

func _target_is_in_area() -> bool:
	return is_instance_valid(target_player)

func _update_animation() -> void:
	if state == GuardianState.ATTACK:
		return

	sprite.position = default_sprite_position
	var frames := IDLE_FRAMES if state == GuardianState.IDLE else MOVE_FRAMES
	var frame_index := int(floor(animation_elapsed * (5.0 if state == GuardianState.IDLE else 9.0))) % frames.size()
	sprite.texture = frames[frame_index]
	if state == GuardianState.IDLE:
		sprite.flip_h = false

func _on_activation_area_body_entered(body: Node2D) -> void:
	if is_defeated or not body.is_in_group("player"):
		return
	target_player = body
	if state == GuardianState.IDLE or state == GuardianState.RETURN:
		state = GuardianState.CHASE

func _on_activation_area_body_exited(body: Node2D) -> void:
	if body == target_player:
		_begin_return()

func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0:
		return

	current_hp = maxi(0, current_hp - amount)
	_update_status()
	if current_hp == 0:
		is_defeated = true
		state = GuardianState.DEFEATED
		velocity = Vector2.ZERO
		set_physics_process(false)
		collision_layer = 0
		collision_mask = 0
		body_shape.set_deferred("disabled", true)
		detection_shape.set_deferred("disabled", true)
		detection_area.set_deferred("monitoring", false)
		status_label.text = ""
		hide()
		queue_free()
		return

	sprite.modulate = Color(1.0, 0.35, 0.35)
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(sprite) and not is_defeated:
		sprite.modulate = Color.WHITE

func _update_status() -> void:
	status_label.text = "[GRIFIN]\nHP: %d/%d" % [current_hp, max_hp]
