extends CharacterBody2D

@export var max_hp: int = 100
@export var move_speed: float = 32.0
@export var contact_damage: int = 10
@export var notice_range: float = 120.0
@export var attack_range: float = 32.0
@export var attack_cooldown_duration: float = 1.2
@export var patrol_min_x: float = 0.0
@export var patrol_max_x: float = 640.0
@export var patrol_direction: float = 1.0
@export var wolf_texture: Texture2D
@export var display_name: String = "SERIGALA ES"

var current_hp: int = 100
var attack_cooldown: float = 0.0
var is_defeated: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel

func _ready() -> void:
	current_hp = max_hp
	patrol_direction = signf(patrol_direction)
	if patrol_direction == 0.0:
		patrol_direction = 1.0
	if wolf_texture:
		sprite.texture = wolf_texture
	_update_status()

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var is_chasing := player != null and global_position.distance_to(player.global_position) <= notice_range
	var move_direction := patrol_direction
	if is_chasing:
		var target_x := clampf(player.global_position.x, patrol_min_x, patrol_max_x)
		var horizontal_distance := target_x - global_position.x
		move_direction = signf(horizontal_distance) if absf(horizontal_distance) > 4.0 else 0.0
		if move_direction != 0.0:
			patrol_direction = move_direction

	velocity = Vector2(move_direction * move_speed, 0.0)
	move_and_slide()

	if global_position.x <= patrol_min_x:
		global_position.x = patrol_min_x
		if not is_chasing:
			patrol_direction = 1.0
	elif global_position.x >= patrol_max_x:
		global_position.x = patrol_max_x
		if not is_chasing:
			patrol_direction = -1.0
	sprite.flip_h = patrol_direction < 0.0

	if player and global_position.distance_to(player.global_position) <= attack_range and attack_cooldown <= 0.0:
		if player.has_method("take_damage"):
			attack_cooldown = attack_cooldown_duration
			player.take_damage(contact_damage)

func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0:
		return

	current_hp = maxi(0, current_hp - amount)
	_update_status()
	if current_hp > 0:
		sprite.modulate = Color(1.0, 0.35, 0.35)
		await get_tree().create_timer(0.15).timeout
		if not is_defeated:
			sprite.modulate = Color.WHITE
		return

	is_defeated = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	queue_free()

func _update_status() -> void:
	status_label.text = "[%s]\nHP: %d/%d" % [display_name, current_hp, max_hp]
