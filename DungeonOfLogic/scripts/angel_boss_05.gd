extends "res://scripts/logic_boss.gd"
class_name AngelBossLevel5

enum CombatState {
	HUNTING,
	AREA_CHARGE,
	AREA_WAVE,
	FLYING,
	MELEE_FIRST,
	MELEE_SECOND,
	MELEE_RECOVERY,
	AREA_RETREAT
}

const ASSET_DIR := "res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/efek_serangan_bos_lv5"
const FRONT_TEXTURE: Texture2D = preload(ASSET_DIR + "/tampilan_depan.png")
const BACK_TEXTURE: Texture2D = preload(ASSET_DIR + "/tampilan_belakang.png")
const RIGHT_TEXTURE: Texture2D = preload(ASSET_DIR + "/tampilan_kanan_kiri1.png")
const LEFT_TEXTURE: Texture2D = preload(ASSET_DIR + "/tampilan_kanan_kiri2.png")
const FLY_LEFT_TEXTURE: Texture2D = preload(ASSET_DIR + "/terbang_kanan_kiri1.png")
const FLY_RIGHT_TEXTURE: Texture2D = preload(ASSET_DIR + "/terbang_kanan_kiri2.png")
const MELEE_FIRST_TEXTURE: Texture2D = preload(ASSET_DIR + "/serangan_1.png")
const MELEE_SECOND_TEXTURE: Texture2D = preload(ASSET_DIR + "/serangan_2.png")
const AREA_TEXTURE: Texture2D = preload(ASSET_DIR + "/serangan_area_baru.png")
const OLD_AREA_TEXTURES: Array[Texture2D] = [
	preload(ASSET_DIR + "/serangan_area1.png"),
	preload(ASSET_DIR + "/serangan_area2.png"),
	preload(ASSET_DIR + "/serangan_area3.png"),
	preload(ASSET_DIR + "/serangan_area4.png"),
	preload(ASSET_DIR + "/serangan_area5.png"),
	preload(ASSET_DIR + "/serangan_area6.png"),
	preload(ASSET_DIR + "/serangan_area7.png"),
	preload(ASSET_DIR + "/serangan_area8.png")
]
const AREA_DIRECTIONS: Array[Vector2] = [
	Vector2(0.707107, 0.707107),
	Vector2(0.0, 1.0),
	Vector2(-0.707107, 0.707107),
	Vector2(-1.0, 0.0),
	Vector2(-0.707107, -0.707107),
	Vector2(0.0, -1.0),
	Vector2(0.707107, -0.707107),
	Vector2(1.0, 0.0)
]
const AREA_EFFECT_SEPARATION: float = 36.0
const INNER_AREA_EFFECT_SCALE: float = 0.75
const AREA_RETREAT_RADIUS: Vector2 = Vector2(160.0, 120.0)

@export_range(48.0, 120.0, 1.0) var boss_display_height: float = 78.0
@export_range(1.0, 20.0, 0.1) var area_attack_interval: float = 5.0
@export_range(0.1, 5.0, 0.1) var area_charge_duration: float = 2.0
@export_range(0.2, 3.0, 0.1) var area_wave_duration: float = 0.95
@export var area_attack_radius: Vector2 = Vector2(210.0, 180.0)
@export_range(0, 200, 1) var area_attack_damage: int = 40
@export_range(4.0, 64.0, 1.0) var area_projectile_hit_radius: float = 28.0
@export_range(80.0, 240.0, 1.0) var fly_trigger_distance: float = 150.0
@export_range(80.0, 260.0, 1.0) var fly_speed: float = 165.0
@export_range(24.0, 120.0, 1.0) var melee_start_distance: float = 62.0
@export_range(24.0, 160.0, 1.0) var melee_attack_range: float = 92.0
@export_range(0.1, 2.0, 0.05) var melee_first_duration: float = 0.4
@export_range(0.1, 2.0, 0.05) var melee_second_duration: float = 0.35

var combat_state: CombatState = CombatState.HUNTING
var area_attack_timer: float = 0.0
var state_timer: float = 0.0
var animation_clock: float = 0.0
var area_wave_elapsed: float = 0.0
var area_wave_origin: Vector2 = Vector2.ZERO
var area_wave_damaged_player: bool = false
var area_retreat_target: Vector2 = Vector2.ZERO
var area_followup_melee: bool = false
var melee_direction: Vector2 = Vector2.DOWN
var facing_view: StringName = &"front"
var facing_texture: Texture2D = FRONT_TEXTURE
var area_sprites: Array[Sprite2D] = []
var old_area_sprites: Array[Sprite2D] = []
var attack_visual: Sprite2D
var melee_second_restore_started: bool = false
var melee_resume_step: int = 1

func _ready() -> void:
	super._ready()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	area_attack_timer = area_attack_interval
	if sprite == null:
		push_error("Sprite2D Angel Boss Level 5 tidak ditemukan.")
		return

	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_set_body_texture(FRONT_TEXTURE)
	_create_attack_visuals()
	_align_status_label()

func _process(delta: float) -> void:
	super._process(delta)
	if is_defeated or sprite == null:
		return

	animation_clock += delta
	var is_flying := combat_state == CombatState.FLYING or combat_state == CombatState.AREA_RETREAT
	var hover_amount := 2.2 if is_flying else 1.25
	if combat_state == CombatState.MELEE_FIRST:
		hover_amount = 0.35
	var sprite_offset := Vector2(
		sin(animation_clock * 2.1) * (1.0 if is_flying else 0.25),
		sin(animation_clock * (4.8 if is_flying else 3.0)) * hover_amount
	)
	if combat_state == CombatState.MELEE_FIRST:
		var progress := 1.0 - clampf(state_timer / melee_first_duration, 0.0, 1.0)
		sprite_offset += melee_direction * (sin(progress * PI) * 8.0)
	sprite.position = sprite_offset
	var desired_rotation := -velocity.x * 0.00042 if is_flying else 0.0
	sprite.rotation = lerp_angle(sprite.rotation, desired_rotation, 1.0 - exp(-delta * 9.0))

	if combat_state == CombatState.AREA_CHARGE:
		_update_area_charge_visuals()
	elif combat_state == CombatState.AREA_WAVE:
		_update_area_wave(delta)
	elif combat_state == CombatState.MELEE_SECOND:
		_update_second_melee_visual()

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if shield_gate != BossGate.NONE and switch_a and switch_b:
		evaluate_shield()

	var player := _get_player()
	if player == null:
		velocity = Vector2.ZERO
		return

	area_attack_timer = maxf(0.0, area_attack_timer - delta)

	match combat_state:
		CombatState.AREA_RETREAT:
			_update_area_retreat(player, delta)
		CombatState.AREA_CHARGE:
			velocity = Vector2.ZERO
			state_timer = maxf(0.0, state_timer - delta)
			if state_timer <= 0.0:
				_start_area_wave()
		CombatState.AREA_WAVE:
			velocity = Vector2.ZERO
		CombatState.FLYING:
			_update_flight(player)
		CombatState.MELEE_FIRST:
			velocity = Vector2.ZERO
			state_timer = maxf(0.0, state_timer - delta)
			if state_timer <= 0.0:
				if _is_target_in_melee_cone(player):
					_start_second_melee(player)
				else:
					melee_resume_step = 2
					_finish_melee()
		CombatState.MELEE_SECOND:
			velocity = Vector2.ZERO
			state_timer = maxf(0.0, state_timer - delta)
			if state_timer <= 0.0:
				_finish_melee()
		CombatState.MELEE_RECOVERY:
			velocity = Vector2.ZERO
			state_timer = maxf(0.0, state_timer - delta)
			if state_timer <= 0.0:
				combat_state = CombatState.HUNTING
		_:
			_update_hunting(player)

func _get_player() -> Node2D:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null and get_parent():
		player = get_parent().get_node_or_null("Player") as Node2D
	return player

func _update_hunting(player: Node2D) -> void:
	var direction := player.global_position - global_position
	var distance := direction.length()
	if distance > fly_trigger_distance:
		combat_state = CombatState.FLYING
		_update_flight(player)
		return

	if area_attack_timer <= area_charge_duration:
		_start_area_retreat(player)
		return

	if distance > melee_start_distance:
		velocity = direction.normalized() * move_speed
		_set_directional_texture(direction, false)
		move_and_slide()
		return

	velocity = Vector2.ZERO
	_set_directional_texture(direction, false)
	if attack_cooldown <= 0.0:
		if melee_resume_step == 2:
			_start_second_melee(player)
		else:
			_start_first_melee(player)

func _update_flight(player: Node2D) -> void:
	var direction := player.global_position - global_position
	var distance := direction.length()
	var stop_distance := melee_start_distance if area_followup_melee else fly_trigger_distance * 0.58
	if distance <= stop_distance:
		velocity = Vector2.ZERO
		combat_state = CombatState.HUNTING
		area_followup_melee = false
		_set_directional_texture(direction, false)
		return

	velocity = direction.normalized() * maxf(fly_speed, move_speed)
	_set_directional_texture(direction, true)
	move_and_slide()

func _start_area_retreat(player: Node2D) -> void:
	var away_direction := (global_position - player.global_position).normalized()
	if away_direction == Vector2.ZERO:
		away_direction = Vector2.UP
	var half_area_reach := _get_projectile_endpoint_for_radius(away_direction, AREA_RETREAT_RADIUS).length() * 0.5
	area_retreat_target = global_position + away_direction * half_area_reach
	state_timer = half_area_reach / maxf(fly_speed, 1.0) + 0.3
	combat_state = CombatState.AREA_RETREAT
	area_followup_melee = false
	_set_directional_texture(away_direction, true)

func _update_area_retreat(player: Node2D, delta: float) -> void:
	var direction := area_retreat_target - global_position
	state_timer = maxf(0.0, state_timer - delta)
	if direction.length() <= 8.0 or state_timer <= 0.0:
		_start_area_charge(player.global_position - global_position)
		return

	velocity = direction.normalized() * maxf(fly_speed, move_speed)
	_set_directional_texture(velocity.normalized(), true)
	move_and_slide()

func _start_area_charge(player_direction: Vector2) -> void:
	combat_state = CombatState.AREA_CHARGE
	state_timer = area_charge_duration
	velocity = Vector2.ZERO
	melee_direction = player_direction.normalized()
	_set_directional_texture(melee_direction, false)
	for index in range(area_sprites.size()):
		area_sprites[index].visible = true
		old_area_sprites[index].visible = true
		var direction := AREA_DIRECTIONS[index]
		_set_area_sprite_state(index, direction * AREA_EFFECT_SEPARATION, 0.28, 0.28)

func _update_area_charge_visuals() -> void:
	var pulse := 0.28 + absf(sin(animation_clock * 5.0)) * 0.12
	for index in range(area_sprites.size()):
		var position := AREA_DIRECTIONS[index] * AREA_EFFECT_SEPARATION
		_set_area_sprite_state(index, position, pulse, 0.28 + pulse * 0.6)

func _start_area_wave() -> void:
	combat_state = CombatState.AREA_WAVE
	area_wave_elapsed = 0.0
	area_wave_origin = global_position
	area_wave_damaged_player = false
	area_attack_timer = area_attack_interval
	velocity = Vector2.ZERO

func _update_area_wave(delta: float) -> void:
	area_wave_elapsed = minf(area_wave_duration, area_wave_elapsed + delta)
	var progress := clampf(area_wave_elapsed / area_wave_duration, 0.0, 1.0)
	var eased_progress := 1.0 - pow(1.0 - progress, 3.0)
	for index in range(area_sprites.size()):
		var direction := AREA_DIRECTIONS[index]
		var start_position := direction * AREA_EFFECT_SEPARATION
		var endpoint := _get_area_projectile_endpoint(direction)
		var position := start_position.lerp(endpoint, eased_progress)
		var alpha := 1.0 if progress < 0.78 else 1.0 - ((progress - 0.78) / 0.22)
		_set_area_sprite_state(index, position, 0.38 + eased_progress * 0.18, alpha)

	_apply_area_damage_if_reached(eased_progress)

	if progress >= 1.0:
		for index in range(area_sprites.size()):
			area_sprites[index].visible = false
			old_area_sprites[index].visible = false
		combat_state = CombatState.FLYING
		area_followup_melee = true

func _set_area_sprite_state(index: int, position: Vector2, target_scale: float, alpha: float) -> void:
	var direction := AREA_DIRECTIONS[index]
	var new_area_sprite := area_sprites[index]
	new_area_sprite.position = position
	new_area_sprite.scale = _get_area_sprite_scale(new_area_sprite, target_scale)
	new_area_sprite.modulate.a = alpha

	var old_area_sprite := old_area_sprites[index]
	old_area_sprite.position = position - direction * AREA_EFFECT_SEPARATION
	old_area_sprite.scale = _get_area_sprite_scale(old_area_sprite, target_scale * INNER_AREA_EFFECT_SCALE)
	old_area_sprite.modulate.a = alpha

func _apply_area_damage_if_reached(progress: float) -> void:
	if area_wave_damaged_player:
		return
	var player := _get_player()
	if player == null or not player.has_method("take_damage"):
		return
	var relative_position := player.global_position - area_wave_origin
	for index in range(AREA_DIRECTIONS.size()):
		var projectile_position := _get_area_projectile_endpoint(AREA_DIRECTIONS[index]) * progress
		if relative_position.distance_to(projectile_position) > area_projectile_hit_radius:
			continue
		player.call("take_damage", area_attack_damage)
		area_wave_damaged_player = true
		return

func _get_area_projectile_endpoint(direction: Vector2) -> Vector2:
	return _get_projectile_endpoint_for_radius(direction, area_attack_radius)

func _get_projectile_endpoint_for_radius(direction: Vector2, radius: Vector2) -> Vector2:
	var max_distance := INF
	if not is_zero_approx(direction.x):
		max_distance = minf(max_distance, radius.x / absf(direction.x))
	if not is_zero_approx(direction.y):
		max_distance = minf(max_distance, radius.y / absf(direction.y))
	return direction * max_distance

func _start_first_melee(player: Node2D) -> void:
	combat_state = CombatState.MELEE_FIRST
	state_timer = melee_first_duration
	melee_direction = (player.global_position - global_position).normalized()
	if melee_direction == Vector2.ZERO:
		melee_direction = Vector2.DOWN
	velocity = Vector2.ZERO
	sprite.texture = MELEE_FIRST_TEXTURE
	sprite.modulate = Color.WHITE
	sprite.flip_h = melee_direction.x < -0.1
	sprite.rotation = 0.0
	_scale_sprite_to_height(sprite, boss_display_height)
	_align_status_label()
	_apply_melee_damage(player)

func _start_second_melee(player: Node2D) -> void:
	melee_resume_step = 1
	combat_state = CombatState.MELEE_SECOND
	state_timer = melee_second_duration
	melee_direction = (player.global_position - global_position).normalized()
	if melee_direction == Vector2.ZERO:
		melee_direction = Vector2.DOWN
	melee_second_restore_started = false
	attack_visual.texture = MELEE_SECOND_TEXTURE
	attack_visual.position = melee_direction * 8.0
	attack_visual.rotation = 0.0
	attack_visual.flip_h = melee_direction.x < -0.1
	attack_visual.scale = _get_attack_sprite_scale(MELEE_SECOND_TEXTURE, boss_display_height)
	attack_visual.modulate = Color(1.0, 1.0, 1.0, 0.0)
	attack_visual.visible = true
	sprite.modulate = Color.WHITE
	_apply_melee_damage(player)

func _update_second_melee_visual() -> void:
	var progress := 1.0 - clampf(state_timer / melee_second_duration, 0.0, 1.0)
	if progress >= 0.78 and not melee_second_restore_started:
		sprite.texture = facing_texture
		sprite.flip_h = false
		sprite.rotation = 0.0
		_scale_sprite_to_height(sprite, boss_display_height)
		_align_status_label()
		melee_second_restore_started = true

	var fade_in := smoothstep(0.0, 0.2, progress)
	var fade_out := 1.0 - smoothstep(0.78, 1.0, progress)
	var attack_alpha := fade_in * fade_out
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0 - attack_alpha)
	attack_visual.modulate = Color(1.0, 1.0, 1.0, attack_alpha)
	attack_visual.position = melee_direction * (8.0 + sin(progress * PI) * 10.0)

func _is_target_in_melee_cone(player: Node2D) -> bool:
	if not is_instance_valid(player):
		return false
	var distance := global_position.distance_to(player.global_position)
	if distance > melee_attack_range:
		return false
	var direction_to_player := (player.global_position - global_position).normalized()
	if direction_to_player != Vector2.ZERO and direction_to_player.dot(melee_direction) < 0.25:
		return false
	return true

func _apply_melee_damage(player: Node2D) -> void:
	if not player.has_method("take_damage") or not _is_target_in_melee_cone(player):
		return
	player.call("take_damage", contact_damage)

func _finish_melee() -> void:
	attack_visual.visible = false
	attack_visual.modulate = Color.WHITE
	_restore_directional_texture()
	combat_state = CombatState.MELEE_RECOVERY
	state_timer = attack_interval

func _restore_directional_texture() -> void:
	sprite.texture = facing_texture
	sprite.modulate = Color.WHITE
	sprite.flip_h = false
	sprite.rotation = 0.0
	_scale_sprite_to_height(sprite, boss_display_height)
	_align_status_label()

func _set_directional_texture(direction: Vector2, flying: bool) -> void:
	if direction.length_squared() <= 0.0001:
		return
	var texture: Texture2D
	if flying:
		texture = FLY_LEFT_TEXTURE if direction.x < 0.0 else FLY_RIGHT_TEXTURE
	elif absf(direction.x) > absf(direction.y) * 1.15:
		facing_view = &"left" if direction.x < 0.0 else &"right"
		texture = LEFT_TEXTURE if facing_view == &"left" else RIGHT_TEXTURE
	elif absf(direction.y) > absf(direction.x) * 1.15:
		facing_view = &"back" if direction.y < 0.0 else &"front"
		texture = BACK_TEXTURE if facing_view == &"back" else FRONT_TEXTURE
	else:
		match facing_view:
			&"left":
				texture = LEFT_TEXTURE
			&"right":
				texture = RIGHT_TEXTURE
			&"back":
				texture = BACK_TEXTURE
			_:
				texture = FRONT_TEXTURE
	if flying:
		sprite.flip_h = false
	if texture != facing_texture:
		facing_texture = texture
	if sprite.texture != texture or sprite.flip_h:
		sprite.texture = texture
		sprite.flip_h = false
		sprite.rotation = 0.0
		_scale_sprite_to_height(sprite, boss_display_height)
		_align_status_label()

func _set_body_texture(texture: Texture2D) -> void:
	facing_texture = texture
	sprite.texture = texture
	sprite.flip_h = false
	sprite.rotation = 0.0
	_scale_sprite_to_height(sprite, boss_display_height)

func _create_attack_visuals() -> void:
	for index in range(AREA_DIRECTIONS.size()):
		var old_area_sprite := Sprite2D.new()
		old_area_sprite.name = "AreaWaveOld%d" % (index + 1)
		old_area_sprite.texture = OLD_AREA_TEXTURES[index]
		old_area_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		old_area_sprite.visible = false
		add_child(old_area_sprite)
		old_area_sprites.append(old_area_sprite)

		var area_sprite := Sprite2D.new()
		area_sprite.name = "AreaWaveNew%d" % (index + 1)
		area_sprite.texture = AREA_TEXTURE
		area_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		area_sprite.rotation = AREA_DIRECTIONS[index].angle() - PI
		area_sprite.visible = false
		add_child(area_sprite)
		area_sprites.append(area_sprite)

	attack_visual = Sprite2D.new()
	attack_visual.name = "MeleeAttackVisual"
	attack_visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	attack_visual.visible = false
	attack_visual.z_index = 1
	add_child(attack_visual)

func _get_area_sprite_scale(area_sprite: Sprite2D, target_scale: float) -> Vector2:
	var texture_size := area_sprite.texture.get_size()
	var longest_side := maxf(texture_size.x, texture_size.y)
	return Vector2.ONE * (target_scale * 120.0 / maxf(longest_side, 1.0))

func _get_attack_sprite_scale(texture: Texture2D, target_height: float) -> Vector2:
	return Vector2.ONE * (target_height / maxf(texture.get_height(), 1.0))

func _scale_sprite_to_height(target: Sprite2D, height: float) -> void:
	target.scale = Vector2.ONE * (height / maxf(target.texture.get_height(), 1.0))

func _align_status_label() -> void:
	super._align_status_label()
	if status_label:
		status_label.position.y = -(boss_display_height * 0.5) - 48.0
