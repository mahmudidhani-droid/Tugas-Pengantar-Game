extends "res://scripts/logic_boss.gd"
class_name GrimReaperBossLevel4

# Boss Level 4 (Grim Reaper) - animasi gerak, serangan 1->2 dengan efek tebasan
# bergerak hingga batas area (110 px), serta serangan area tiap 5 detik:
# jeda 0,5s (pose serangan_area) -> muncul altar serangan area selama 0,5s ->
# tampil efek serangan area + tengkorak bergerak di sekitar area selama 1,5s.

enum AreaPhase {
	NONE,
	POSE_DELAY,
	ALTAR_DELAY,
	EFFECT_ACTIVE
}

const REAPER_ASSET_DIR := "res://assets/pixel_art_maps_assets_pack/02_dark_castle/bos_lv4_efek_anim"
const WAVE_RIGHT_TEX_PATH := REAPER_ASSET_DIR + "/efek_serangan_kanan2.png"
const WAVE_LEFT_TEX_PATH := REAPER_ASSET_DIR + "/efek_serangan_kiri2.png"
const ALTAR_TEX_PATH := REAPER_ASSET_DIR + "/altar_serangan_area.png"
const AREA_EFFECT_TEX_PATH := REAPER_ASSET_DIR + "/efek_serangan_area.png"
const SKULL_1_TEX_PATH := REAPER_ASSET_DIR + "/tengkorak_1.png"
const SKULL_2_TEX_PATH := REAPER_ASSET_DIR + "/tengkorak_2.png"
const RITUAL_SHADER_PATH := "res://scripts/dark_ritual.gdshader"
const SKULL_COUNT := 6
const AREA_IMPACT_COUNT := 12
const AREA_IMPACT_OFFSETS: Array[Vector2] = [
	Vector2(0.00, -0.44),
	Vector2(-0.54, -0.34),
	Vector2(0.24, -0.28),
	Vector2(0.66, -0.18),
	Vector2(-0.60, -0.02),
	Vector2(0.48, 0.06),
	Vector2(-0.74, 0.22),
	Vector2(0.72, 0.20),
	Vector2(-0.44, 0.40),
	Vector2(0.14, 0.42),
	Vector2(0.52, 0.50),
	Vector2(-0.24, 0.58)
]
const AREA_SPOT_SCALES: Array[float] = [
	0.175, 0.160, 0.170, 0.155,
	0.165, 0.175, 0.160, 0.170,
	0.180, 0.185, 0.165, 0.175
]
const AREA_SPOT_STAGGERS: Array[float] = [
	0.00, 0.04, 0.02, 0.07,
	0.03, 0.01, 0.06, 0.02,
	0.05, 0.01, 0.07, 0.04
]
const AREA_CONTAINER_OFFSET := Vector2(0.0, 2.0)

class DarkBoundaryOverlay extends Node2D:
	var attack_radius: float = 110.0
	var phase: int = 0 # 0=none, 1=pose delay, 2=altar delay, 3=effect active
	var phase_progress: float = 0.0
	var phase_elapsed: float = 0.0
	var wave_active: bool = false
	var wave_pos: Vector2 = Vector2.ZERO
	var wave_dir: float = 1.0
	var wave_progress: float = 0.0

	func _draw() -> void:
		if wave_active and attack_radius > 1.0:
			var w_fade := 1.0 - clampf((wave_progress - 0.72) / 0.28, 0.0, 1.0)
			var w_ang := 0.0 if wave_dir >= 0.0 else PI
			draw_arc(Vector2.ZERO, attack_radius, w_ang - 0.55, w_ang + 0.55, 24, Color(0.78, 0.28, 1.0, 0.55 * w_fade), 2.5, true)
			draw_circle(wave_pos, 18.0, Color(0.68, 0.22, 1.0, 0.16 * w_fade))

		if phase == 0 or attack_radius <= 1.0:
			return

		var boundary_alpha := 1.0
		var pulse := 0.5 + 0.5 * sin(phase_elapsed * 12.0)
		if phase == 1:
			boundary_alpha = clampf(phase_progress * 3.5, 0.0, 1.0)
		elif phase == 3:
			boundary_alpha = clampf((1.0 - phase_progress) / 0.22, 0.0, 1.0)

		var fill_alpha := (0.10 + 0.04 * pulse) * boundary_alpha
		if phase >= 2:
			fill_alpha = (0.18 + 0.05 * pulse) * boundary_alpha
		draw_circle(Vector2.ZERO, attack_radius, Color(0.45, 0.10, 0.85, fill_alpha))

		# Lingkaran batas area ungu (luas sama persis dengan Boss Lv2: radius 110 px).
		draw_arc(Vector2.ZERO, attack_radius + 2.5, 0.0, TAU, 64, Color(0.68, 0.20, 1.0, 0.36 * boundary_alpha), 6.5, true)
		var ring_col := Color(0.84, 0.42 + 0.18 * pulse, 1.0, (0.85 + 0.14 * pulse) * boundary_alpha)
		draw_arc(Vector2.ZERO, attack_radius, 0.0, TAU, 64, ring_col, 2.8, true)
		draw_arc(Vector2.ZERO, maxf(4.0, attack_radius - 4.0), 0.0, TAU, 64, Color(0.95, 0.72, 1.0, 0.42 * boundary_alpha), 1.2, true)

		if phase == 3:
			for b in range(3):
				var br := attack_radius * (0.48 + 0.20 * float(b))
				var spin := phase_elapsed * (5.5 - float(b) * 0.9) + float(b) * 1.8
				draw_arc(Vector2.ZERO, br, spin, spin + PI * 0.75, 24, Color(0.82, 0.36, 1.0, 0.42 * boundary_alpha), 3.0, true)

@export_range(1.0, 20.0, 0.1) var area_attack_interval: float = 5.0
@export_range(10.0, 300.0, 1.0) var area_attack_radius: float = 110.0
@export_range(0, 200, 1) var area_attack_damage: int = 25
@export_range(0.1, 2.0, 0.05) var area_pose_delay: float = 0.5
@export_range(0.1, 2.0, 0.05) var area_altar_delay: float = 0.5
@export_range(0.1, 3.0, 0.05) var area_effect_duration: float = 1.5
@export_range(0.1, 1.5, 0.05) var attack2_wave_duration: float = 0.42

var area_attack_timer: float = 5.0
var _facing_left: bool = false

var area_effect_node: Node2D = null
var area_telegraph_node: Node2D = null
var area_boundary_overlay: DarkBoundaryOverlay = null
var area_altar_sprite: Sprite2D = null
var area_effect_bursts: Array[Sprite2D] = []
var area_skulls: Array[Sprite2D] = []

var attack2_wave_sprite: Sprite2D = null
var attack2_wave_active: bool = false
var attack2_wave_elapsed: float = 0.0
var attack2_wave_dir: float = 1.0
var attack2_wave_hit: bool = false

var area_effect_active: bool = false
var area_phase: AreaPhase = AreaPhase.NONE
var area_phase_elapsed: float = 0.0
var area_took_pose: bool = false
var area_damage_applied: bool = false

func _ready() -> void:
	super._ready()
	area_attack_timer = area_attack_interval
	if anim_sprite:
		anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle_kanan"):
			anim_sprite.play("idle_kanan")
	_build_reaper_effects()

func _build_reaper_effects() -> void:
	area_telegraph_node = get_node_or_null("TelegraphDarkArea") as Node2D
	if area_telegraph_node == null:
		area_telegraph_node = Node2D.new()
		area_telegraph_node.name = "TelegraphDarkArea"
		area_telegraph_node.position = AREA_CONTAINER_OFFSET
		area_telegraph_node.z_index = 1
		add_child(area_telegraph_node)

	area_boundary_overlay = DarkBoundaryOverlay.new()
	area_boundary_overlay.name = "BatasArea"
	area_boundary_overlay.attack_radius = area_attack_radius
	area_telegraph_node.add_child(area_boundary_overlay)

	# Efek serangan ke-2 (bergerak ke batas area = area_attack_radius).
	var wave_sprite := Sprite2D.new()
	wave_sprite.name = "EfekSerangan2"
	wave_sprite.texture = load(WAVE_RIGHT_TEX_PATH) as Texture2D
	wave_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	wave_sprite.centered = true
	wave_sprite.z_index = 3
	wave_sprite.visible = false
	area_telegraph_node.add_child(wave_sprite)
	attack2_wave_sprite = wave_sprite

	# Container serangan area (altar + efek pilar tengkorak + tengkorak bergerak).
	area_effect_node = get_node_or_null("EfekSeranganArea") as Node2D
	if area_effect_node == null:
		area_effect_node = Node2D.new()
		area_effect_node.name = "EfekSeranganArea"
		area_effect_node.position = AREA_CONTAINER_OFFSET
		area_effect_node.z_index = 2
		area_effect_node.visible = false
		add_child(area_effect_node)
	else:
		area_effect_node.visible = false
		for child in area_effect_node.get_children():
			child.queue_free()

	var ritual_shader := load(RITUAL_SHADER_PATH) as Shader
	var ritual_mat: ShaderMaterial = null
	if ritual_shader:
		ritual_mat = ShaderMaterial.new()
		ritual_mat.shader = ritual_shader

	# Altar serangan area (mengisi lingkaran batas area).
	var altar_tex := load(ALTAR_TEX_PATH) as Texture2D
	if altar_tex:
		var altar := Sprite2D.new()
		altar.name = "AltarSeranganArea"
		altar.texture = altar_tex
		altar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		altar.centered = true
		altar.position = Vector2(0.0, -8.0)
		altar.z_index = -2
		if ritual_mat:
			altar.material = ritual_mat
		altar.visible = false
		area_effect_node.add_child(altar)
		area_altar_sprite = altar

	# Efek serangan area (12 ledakan arwah & tengkorak kecil tersebar di dalam altar, setinggi kepala bos).
	var eff_tex := load(AREA_EFFECT_TEX_PATH) as Texture2D
	if eff_tex:
		for i in range(AREA_IMPACT_COUNT):
			var eff := Sprite2D.new()
			eff.name = "EfekLedakanArea%d" % (i + 1)
			eff.texture = eff_tex
			eff.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			eff.centered = false
			eff.offset = Vector2(-128.0, -249.0)
			eff.position = AREA_IMPACT_OFFSETS[i] * area_attack_radius
			eff.z_index = -2 if AREA_IMPACT_OFFSETS[i].y < -0.05 else 0
			var base_sc := AREA_SPOT_SCALES[i]
			eff.scale = Vector2(base_sc, base_sc)
			if ritual_mat:
				var mat := ritual_mat.duplicate() as ShaderMaterial
				mat.set_shader_parameter("flame_speed", 8.5 + float(i % 4) * 1.4)
				eff.material = mat
			eff.visible = false
			area_effect_node.add_child(eff)
			area_effect_bursts.append(eff)

	# Tengkorak bergerak mengelilingi area.
	var sk1_tex := load(SKULL_1_TEX_PATH) as Texture2D
	var sk2_tex := load(SKULL_2_TEX_PATH) as Texture2D
	for i in range(SKULL_COUNT):
		var sk := Sprite2D.new()
		sk.name = "Tengkorak%d" % (i + 1)
		sk.texture = sk1_tex if (i % 2 == 0) else sk2_tex
		sk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sk.centered = true
		sk.scale = Vector2(0.13, 0.13)
		sk.z_index = 2
		sk.visible = false
		area_effect_node.add_child(sk)
		area_skulls.append(sk)

func _play_move_anim(dir: Vector2, moving: bool) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if absf(dir.x) > 0.05:
		_facing_left = dir.x < 0.0
	var anim_name := ""
	if moving:
		anim_name = "walk_kiri" if _facing_left else "walk_kanan"
	else:
		anim_name = "idle_kiri" if _facing_left else "idle_kanan"
	if anim_sprite.sprite_frames.has_animation(anim_name) and anim_sprite.animation != StringName(anim_name):
		anim_sprite.play(anim_name)

func _get_melee_combo_count() -> int:
	return 2

func _is_area_attack_active() -> bool:
	return area_effect_active

func _on_melee_step_played(step: int, facing_left: bool, _target: Node2D) -> void:
	if step == 2:
		_launch_attack2_wave(facing_left)

func _launch_attack2_wave(facing_left: bool) -> void:
	if attack2_wave_sprite == null:
		return
	attack2_wave_active = true
	attack2_wave_elapsed = 0.0
	attack2_wave_dir = -1.0 if facing_left else 1.0
	attack2_wave_hit = false
	var tex_path := WAVE_LEFT_TEX_PATH if facing_left else WAVE_RIGHT_TEX_PATH
	attack2_wave_sprite.texture = load(tex_path) as Texture2D
	attack2_wave_sprite.position = Vector2(attack2_wave_dir * 16.0, -8.0)
	attack2_wave_sprite.visible = true
	_update_attack2_wave(0.0)

func _update_attack2_wave(delta: float) -> void:
	if not attack2_wave_active or attack2_wave_sprite == null:
		return
	attack2_wave_elapsed += delta
	var dur := maxf(0.08, attack2_wave_duration)
	var t := clampf(attack2_wave_elapsed / dur, 0.0, 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 2.0)
	var dist_x := lerpf(16.0, area_attack_radius, ease_t)
	var pos := Vector2(attack2_wave_dir * dist_x, -8.0)
	attack2_wave_sprite.position = pos
	var sc := lerpf(0.20, 0.34, sin(t * PI * 0.7 + 0.3))
	attack2_wave_sprite.scale = Vector2(sc, sc)
	var alpha := 1.0 - clampf((t - 0.72) / 0.28, 0.0, 1.0)
	attack2_wave_sprite.modulate = Color(1.1, 1.0, 1.15, alpha)

	if not attack2_wave_hit and not is_defeated:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null and get_parent():
			player = get_parent().get_node_or_null("Player") as Node2D
		if player and player.has_method("take_damage"):
			var wave_world := global_position + AREA_CONTAINER_OFFSET + pos
			if player.global_position.distance_to(wave_world) <= 28.0 and player.global_position.distance_to(global_position) <= area_attack_radius:
				attack2_wave_hit = true
				player.take_damage(contact_damage)

	if area_boundary_overlay:
		area_boundary_overlay.wave_active = true
		area_boundary_overlay.wave_pos = pos
		area_boundary_overlay.wave_dir = attack2_wave_dir
		area_boundary_overlay.wave_progress = t
		area_boundary_overlay.queue_redraw()

	if t >= 1.0:
		attack2_wave_active = false
		attack2_wave_sprite.visible = false
		if area_boundary_overlay:
			area_boundary_overlay.wave_active = false
			area_boundary_overlay.queue_redraw()

func _process(delta: float) -> void:
	super._process(delta)
	if is_defeated:
		if area_effect_active:
			_end_area_attack()
		if attack2_wave_active and attack2_wave_sprite:
			attack2_wave_active = false
			attack2_wave_sprite.visible = false
		return

	if attack2_wave_active:
		_update_attack2_wave(delta)

	if area_phase == AreaPhase.NONE:
		area_attack_timer -= delta
		if area_attack_timer <= 0.0:
			area_attack_timer = area_attack_interval
			_trigger_area_attack()
		return

	area_phase_elapsed += delta
	if area_phase == AreaPhase.POSE_DELAY:
		_update_pose_delay()
		if area_phase_elapsed >= area_pose_delay:
			_begin_altar_phase()
	elif area_phase == AreaPhase.ALTAR_DELAY:
		_update_altar_phase()
		if area_phase_elapsed >= area_altar_delay:
			_begin_effect_phase()
	elif area_phase == AreaPhase.EFFECT_ACTIVE:
		_update_effect_phase()
		if area_phase_elapsed >= area_effect_duration:
			_end_area_attack()

func _physics_process(delta: float) -> void:
	if area_effect_active:
		if is_defeated:
			return
		velocity = Vector2.ZERO
		hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
		attack_cooldown = maxf(0.0, attack_cooldown - delta)
		if shield_gate != BossGate.NONE and switch_a and switch_b:
			evaluate_shield()
		return
	super._physics_process(delta)

func _trigger_area_attack() -> void:
	if is_defeated or area_effect_active:
		return
	area_effect_active = true
	area_phase = AreaPhase.POSE_DELAY
	area_phase_elapsed = 0.0
	area_damage_applied = false
	area_took_pose = false

	if area_boundary_overlay:
		area_boundary_overlay.attack_radius = area_attack_radius

	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("attack_area"):
		attack_anim_busy = true
		area_took_pose = true
		anim_sprite.play("attack_area")

	if area_effect_node:
		area_effect_node.visible = false
	if area_altar_sprite:
		area_altar_sprite.visible = false
	for eff in area_effect_bursts:
		eff.visible = false
	for sk in area_skulls:
		sk.visible = false

	_update_pose_delay()

func _update_pose_delay() -> void:
	var t := clampf(area_phase_elapsed / maxf(0.05, area_pose_delay), 0.0, 1.0)
	if area_boundary_overlay:
		area_boundary_overlay.phase = 1
		area_boundary_overlay.phase_progress = t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.queue_redraw()

func _begin_altar_phase() -> void:
	if not is_instance_valid(self) or is_defeated:
		_end_area_attack()
		return
	area_phase = AreaPhase.ALTAR_DELAY
	area_phase_elapsed = 0.0
	if area_effect_node:
		area_effect_node.visible = true
	if area_altar_sprite:
		area_altar_sprite.visible = true
	_update_altar_phase()

func _update_altar_phase() -> void:
	var t := clampf(area_phase_elapsed / maxf(0.05, area_altar_delay), 0.0, 1.0)
	var target_sc := (area_attack_radius * 2.02) / 244.0
	if area_altar_sprite:
		var pop := 1.0 - pow(1.0 - clampf(t * 2.4, 0.0, 1.0), 3.0)
		var sc := lerpf(0.25, target_sc, pop)
		area_altar_sprite.scale = Vector2(sc, sc * 0.92)
		area_altar_sprite.modulate = Color(1.08, 1.0, 1.12, clampf(t * 3.0 + 0.3, 0.0, 1.0))
	if area_boundary_overlay:
		area_boundary_overlay.phase = 2
		area_boundary_overlay.phase_progress = t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.queue_redraw()

func _begin_effect_phase() -> void:
	if not is_instance_valid(self) or is_defeated:
		_end_area_attack()
		return
	area_phase = AreaPhase.EFFECT_ACTIVE
	area_phase_elapsed = 0.0
	for eff in area_effect_bursts:
		eff.visible = true
	for sk in area_skulls:
		sk.visible = true
	_update_effect_phase()

	if not area_damage_applied:
		area_damage_applied = true
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null and get_parent():
			player = get_parent().get_node_or_null("Player") as Node2D
		if player and player.has_method("take_damage"):
			if player.global_position.distance_to(global_position) <= area_attack_radius:
				player.take_damage(area_attack_damage)

func _update_effect_phase() -> void:
	var dur := maxf(0.1, area_effect_duration)
	var raw_t := clampf(area_phase_elapsed / dur, 0.0, 1.0)
	var fade_start := maxf(0.4, dur - 0.32)
	var alpha := 1.0
	if area_phase_elapsed > fade_start:
		alpha = 1.0 - clampf((area_phase_elapsed - fade_start) / maxf(0.05, dur - fade_start), 0.0, 1.0)

	var altar_sc := (area_attack_radius * 2.02) / 244.0
	if area_altar_sprite:
		var pulse := 1.0 + 0.03 * sin(area_phase_elapsed * 14.0)
		area_altar_sprite.scale = Vector2(altar_sc * pulse, altar_sc * 0.92 * pulse)
		area_altar_sprite.modulate = Color(1.12, 1.02, 1.15, alpha)

	var pop := 1.0 - pow(1.0 - clampf(area_phase_elapsed / 0.18, 0.0, 1.0), 3.0)
	for i in range(area_effect_bursts.size()):
		var eff := area_effect_bursts[i]
		var stagger := AREA_SPOT_STAGGERS[i]
		var local_t := area_phase_elapsed - stagger
		if local_t < 0.0:
			eff.visible = false
			continue
		eff.visible = true
		eff.position = AREA_IMPACT_OFFSETS[i] * area_attack_radius
		var base_sc := AREA_SPOT_SCALES[i]
		var sx := 1.0
		var sy := 1.0
		var eff_alpha := alpha
		if local_t < 0.14:
			var lp := clampf(local_t / 0.14, 0.0, 1.0)
			var ep := 1.0 - pow(1.0 - lp, 3.0)
			sx = lerpf(0.40, 1.14, ep)
			sy = lerpf(0.12, 1.22, ep)
		elif local_t < 0.28:
			var sp := clampf((local_t - 0.14) / 0.14, 0.0, 1.0)
			sx = lerpf(1.14, 1.0, sp)
			sy = lerpf(1.22, 1.0, sp)
		else:
			var fl := sin(area_phase_elapsed * 18.0 + float(i) * 1.3)
			sx = 1.0 + 0.03 * cos(area_phase_elapsed * 14.0 + float(i))
			sy = 1.0 + 0.05 * fl
		if area_phase_elapsed > fade_start:
			var ft := clampf((area_phase_elapsed - fade_start) / maxf(0.05, dur - fade_start), 0.0, 1.0)
			sy *= lerpf(1.0, 0.35, ft)
		eff.scale = Vector2(base_sc * sx, base_sc * sy)
		eff.modulate = Color(1.08, 1.0, 1.14, 0.95 * eff_alpha)

	# Tengkorak bergerak mengorbit & bermanuver di sekitar batas area (110 px).
	for i in range(area_skulls.size()):
		var sk := area_skulls[i]
		var dir_sign := 1.0 if (i % 2 == 0) else -1.0
		var orbit_r := area_attack_radius * (0.55 + 0.34 * (0.5 + 0.5 * sin(area_phase_elapsed * 2.6 + float(i) * 1.4)))
		var ang := TAU * float(i) / float(SKULL_COUNT) + dir_sign * area_phase_elapsed * (3.4 + 0.5 * float(i % 3))
		var pos := Vector2(cos(ang), sin(ang) * 0.78) * orbit_r + Vector2(0.0, -14.0 + sin(area_phase_elapsed * 7.0 + float(i)) * 8.0)
		sk.position = pos
		var vel_x := -sin(ang) * dir_sign
		sk.flip_h = vel_x < 0.0
		var sk_sc := (0.12 + 0.02 * sin(area_phase_elapsed * 10.0 + float(i))) * clampf(pop + 0.25, 0.0, 1.0)
		sk.scale = Vector2(sk_sc, sk_sc)
		sk.modulate = Color(1.1, 1.0, 1.15, alpha)

	if area_boundary_overlay:
		area_boundary_overlay.phase = 3
		area_boundary_overlay.phase_progress = raw_t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.queue_redraw()

func _end_area_attack() -> void:
	area_phase = AreaPhase.NONE
	area_phase_elapsed = 0.0
	area_effect_active = false
	area_damage_applied = false

	if area_boundary_overlay:
		area_boundary_overlay.phase = 0
		area_boundary_overlay.queue_redraw()
	if area_effect_node:
		area_effect_node.visible = false
	if area_altar_sprite:
		area_altar_sprite.visible = false
	for eff in area_effect_bursts:
		eff.visible = false
	for sk in area_skulls:
		sk.visible = false

	if area_took_pose:
		area_took_pose = false
		attack_anim_busy = false
		if not is_defeated:
			_play_move_anim(_last_dir, false)

func die() -> void:
	_end_area_attack()
	if attack2_wave_active and attack2_wave_sprite:
		attack2_wave_active = false
		attack2_wave_sprite.visible = false
	super.die()
