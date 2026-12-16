extends CharacterBody2D
class_name DarkCastleGatekeeper

enum GatekeeperState { IDLE, MELEE_ATTACK, RANGED_WINDUP }

@export var display_name: String = "PENJAGA GERBANG"
@export var max_hp: int = 200
@export var melee_damage: int = 20
@export var ranged_damage: int = 15
@export var melee_range: float = 38.0
@export var move_speed: float = 46.0
@export var melee_interval: float = 1.0
@export var melee_animation_duration: float = 0.35
@export var ranged_windup_duration: float = 0.35
@export var ranged_cooldown_duration: float = 3.0
@export var projectile_speed: float = 240.0
@export var explosion_radius: float = 32.0
@export var explosion_duration: float = 0.35
@export var display_height: float = 48.0
@export var drop_loot_on_defeat: bool = true

@export var idle_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/tampilan1.png")
@export var walk_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/jalan_kanan_kiri1.png")
@export var melee_frames: Array[Texture2D] = [
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/serangan1.png"),
	preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/serangan2.png")
]
@export var ranged_cast_frame: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/serangan_jauh.png")
@export var target_marker_texture: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/tanda_target.png")
@export var magic_orb_texture: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/bola_sihir.png")
@export var explosion_texture: Texture2D = preload("res://assets/pixel_art_maps_assets_pack/02_dark_castle/monster_penjaga_gerbang/Penjaga_gerbang/ledakan_sihir.png")

@export var ranged_area: Area2D
@export var melee_chase_area: Area2D

var current_hp: int = 200
var is_defeated: bool = false
var state: GatekeeperState = GatekeeperState.IDLE
var home_position: Vector2 = Vector2.ZERO
var player_in_ranged_area: bool = false
var player_in_melee_area: bool = false
var target_player: Node2D
var facing_left: bool = false
var fixed_scale: float = 0.3478

var melee_cooldown: float = 0.0
var next_melee_index: int = 0
var active_melee_index: int = 0
var melee_time: float = 0.0
var melee_hit_applied: bool = false

var ranged_cooldown: float = 0.0
var ranged_windup_time: float = 0.0
var ranged_attack_in_flight: bool = false
var locked_target_pos: Vector2 = Vector2.ZERO
var active_target_marker: Sprite2D
var active_orb: Sprite2D
var active_explosion: Sprite2D
var explosion_timer: float = 0.0

var loot_scene: PackedScene = preload("res://scenes/loot_item.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var status_label: Label = $StatusLabel


func _ready() -> void:
	current_hp = max_hp
	home_position = global_position
	if idle_frame != null and idle_frame.get_height() > 0:
		fixed_scale = display_height / float(idle_frame.get_height())
	sprite.scale = Vector2.ONE * fixed_scale
	sprite.reset_physics_interpolation()

	if ranged_area:
		ranged_area.body_entered.connect(_on_ranged_area_body_entered)
		ranged_area.body_exited.connect(_on_ranged_area_body_exited)
	if melee_chase_area:
		melee_chase_area.body_entered.connect(_on_melee_area_body_entered)
		melee_chase_area.body_exited.connect(_on_melee_area_body_exited)

	_set_frame(idle_frame, facing_left)
	_update_status()


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	if not ranged_attack_in_flight:
		ranged_cooldown = maxf(0.0, ranged_cooldown - delta)

	_update_active_ranged_effects(delta)

	var player := target_player if is_instance_valid(target_player) else get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		facing_left = player.global_position.x < global_position.x

	match state:
		GatekeeperState.MELEE_ATTACK:
			_update_melee_attack(delta, player)
			return
		GatekeeperState.RANGED_WINDUP:
			_update_ranged_windup(delta)
			return

	velocity = Vector2.ZERO

	if player == null:
		_set_frame(idle_frame, facing_left)
		return

	var dist := global_position.distance_to(player.global_position)

	# Close range: melee attack 1 or 2 alternating with 1.0s pause between each hit
	if dist <= melee_range:
		velocity = Vector2.ZERO
		if melee_cooldown <= 0.0:
			_begin_melee_attack(player)
		else:
			_set_frame(idle_frame, facing_left)
		return

	# Inside marked upper-bridge melee chase area: walk toward player to attack melee
	if player_in_melee_area:
		var dir := global_position.direction_to(player.global_position)
		velocity = dir * move_speed
		move_and_slide()
		if absf(dir.x) > 0.05:
			facing_left = dir.x < 0.0
		_set_frame(walk_frame if walk_frame != null else idle_frame, facing_left)
		return

	# Return to guard post if outside melee chase area
	if global_position.distance_to(home_position) > 4.0:
		var back_dir := global_position.direction_to(home_position)
		velocity = back_dir * move_speed
		move_and_slide()
		if absf(back_dir.x) > 0.05:
			facing_left = back_dir.x < 0.0
		_set_frame(walk_frame if walk_frame != null else idle_frame, facing_left)
	else:
		velocity = Vector2.ZERO
		_set_frame(idle_frame, facing_left)

	# Inside large ranged area (and outside melee chase area): launch locked-target magic orb
	if player_in_ranged_area and not ranged_attack_in_flight and ranged_cooldown <= 0.0:
		_begin_ranged_attack(player)
		return


func _begin_melee_attack(player: Node2D) -> void:
	state = GatekeeperState.MELEE_ATTACK
	melee_time = 0.0
	melee_hit_applied = false
	active_melee_index = next_melee_index
	if not melee_frames.is_empty():
		next_melee_index = (next_melee_index + 1) % melee_frames.size()
		_set_frame(melee_frames[active_melee_index], player.global_position.x < global_position.x)


func _update_melee_attack(delta: float, player: Node2D) -> void:
	melee_time += delta
	var progress := minf(melee_time / maxf(melee_animation_duration, 0.05), 1.0)
	if not melee_frames.is_empty():
		_set_frame(melee_frames[active_melee_index], facing_left)

	if not melee_hit_applied and progress >= 0.45:
		melee_hit_applied = true
		if is_instance_valid(player) \
				and global_position.distance_to(player.global_position) <= melee_range + 8.0 \
				and player.has_method("take_damage"):
			player.take_damage(melee_damage)

	if progress >= 1.0:
		melee_cooldown = melee_interval
		state = GatekeeperState.IDLE
		_set_frame(idle_frame, facing_left)


func _begin_ranged_attack(player: Node2D) -> void:
	state = GatekeeperState.RANGED_WINDUP
	ranged_windup_time = 0.0
	ranged_attack_in_flight = true
	locked_target_pos = player.global_position
	_set_frame(ranged_cast_frame, locked_target_pos.x < global_position.x)
	_spawn_target_marker(locked_target_pos)


func _update_ranged_windup(delta: float) -> void:
	ranged_windup_time += delta
	_set_frame(ranged_cast_frame, locked_target_pos.x < global_position.x)
	if ranged_windup_time >= ranged_windup_duration:
		_spawn_magic_orb()
		state = GatekeeperState.IDLE
		_set_frame(idle_frame, facing_left)


func _spawn_target_marker(pos: Vector2) -> void:
	_clear_node(active_target_marker)
	var parent_node := get_parent()
	if parent_node == null or target_marker_texture == null:
		return
	var marker := Sprite2D.new()
	marker.texture = target_marker_texture
	marker.global_position = pos
	marker.scale = Vector2.ONE * 0.55
	marker.z_index = 1
	parent_node.add_child(marker)
	active_target_marker = marker


func _spawn_magic_orb() -> void:
	_clear_node(active_orb)
	var parent_node := get_parent()
	if parent_node == null or magic_orb_texture == null:
		_trigger_explosion()
		return
	var orb := Sprite2D.new()
	orb.texture = magic_orb_texture
	orb.global_position = global_position + Vector2(0.0, -8.0)
	orb.scale = Vector2.ONE * 0.35
	orb.z_index = 8
	parent_node.add_child(orb)
	active_orb = orb


func _update_active_ranged_effects(delta: float) -> void:
	if is_instance_valid(active_orb):
		var to_target := locked_target_pos - active_orb.global_position
		var step := projectile_speed * delta
		if to_target.length() <= step:
			active_orb.global_position = locked_target_pos
			_clear_node(active_orb)
			active_orb = null
			_trigger_explosion()
		else:
			active_orb.global_position += to_target.normalized() * step
			active_orb.rotation = to_target.angle()

	if is_instance_valid(active_explosion):
		explosion_timer -= delta
		if explosion_timer <= 0.0:
			_clear_node(active_explosion)
			active_explosion = null
			_clear_node(active_target_marker)
			active_target_marker = null
			ranged_attack_in_flight = false
			ranged_cooldown = ranged_cooldown_duration


func _trigger_explosion() -> void:
	var parent_node := get_parent()
	if parent_node != null and explosion_texture != null:
		var exp_sprite := Sprite2D.new()
		exp_sprite.texture = explosion_texture
		exp_sprite.global_position = locked_target_pos
		exp_sprite.scale = Vector2.ONE * 0.42
		exp_sprite.z_index = 9
		parent_node.add_child(exp_sprite)
		active_explosion = exp_sprite
		explosion_timer = explosion_duration
	else:
		_clear_node(active_target_marker)
		active_target_marker = null
		ranged_attack_in_flight = false
		ranged_cooldown = ranged_cooldown_duration

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null \
			and player.global_position.distance_to(locked_target_pos) <= explosion_radius \
			and player.has_method("take_damage"):
		player.take_damage(ranged_damage)


func _set_frame(frame: Texture2D, face_left: bool) -> void:
	if frame == null or sprite == null:
		return
	sprite.texture = frame
	sprite.flip_h = face_left


func _on_ranged_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_player = body
		player_in_ranged_area = true


func _on_ranged_area_body_exited(body: Node2D) -> void:
	if body == target_player or body.is_in_group("player"):
		player_in_ranged_area = false
		if not player_in_melee_area:
			target_player = null


func _on_melee_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_player = body
		player_in_melee_area = true


func _on_melee_area_body_exited(body: Node2D) -> void:
	if body == target_player or body.is_in_group("player"):
		player_in_melee_area = false
		if not player_in_ranged_area:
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
	_cleanup_ranged_effects()
	if drop_loot_on_defeat:
		_spawn_loot()
	queue_free()


func _cleanup_ranged_effects() -> void:
	_clear_node(active_target_marker)
	_clear_node(active_orb)
	_clear_node(active_explosion)
	active_target_marker = null
	active_orb = null
	active_explosion = null


func _clear_node(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()


func _spawn_loot() -> void:
	if loot_scene and get_parent():
		var loot := loot_scene.instantiate() as Node2D
		loot.position = position
		get_parent().call_deferred("add_child", loot)


func _update_status() -> void:
	if status_label:
		status_label.text = "[%s]\nHP: %d/%d" % [display_name, current_hp, max_hp]
