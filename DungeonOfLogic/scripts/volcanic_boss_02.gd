extends "res://scripts/logic_boss.gd"
class_name VolcanicBossLevel2

# Boss Level 2 (Magma Titan) - tampilan baru + serangan baru.
# Serangan jarak dekat: urutan serangan 1 -> 2 (serangan_kanan/kiri 1 dan 2).
# Serangan area: boss mengambil pose serangan_area dan diam di tempat.
# Fase 1 (area_delay_duration): batas lingkaran area menyala muncul mengelilingi
# boss disertai target jatuhan dan 12 meteor (meteor_area.png) yang meluncur
# jatuh secara animatif dari langit menuju titik tersebar di dalam lingkaran.
# Fase 2 (area_effect_duration): saat meteor menghantam tanah, muncul gelombang
# kejut, bara api, serta 12 ledakan duri lava (efek_serangan_area.png) yang
# menyembur animatif di dalam batas lingkaran, lalu meredup bersih.

enum AreaPhase {
	NONE,
	TELEGRAPH_METEORS,
	EXPLOSION
}

const AREA_FLAME_DIR := "res://assets/pixel_art_maps_assets_pack/04_volcanic_core/bos_lv2_efek_anim"
const AREA_EXPLOSION_TEXTURE_PATH := AREA_FLAME_DIR + "/efek_serangan_area.png"
const AREA_METEOR_TEXTURE_PATH := AREA_FLAME_DIR + "/meteor_area.png"
const AREA_IMPACT_COUNT := 12
const AREA_IMPACT_OFFSETS: Array[Vector2] = [
	Vector2(0.00, -0.76),
	Vector2(-0.54, -0.52),
	Vector2(0.22, -0.44),
	Vector2(0.66, -0.34),
	Vector2(-0.58, -0.08),
	Vector2(0.48, 0.04),
	Vector2(-0.76, 0.30),
	Vector2(0.74, 0.26),
	Vector2(-0.44, 0.54),
	Vector2(0.12, 0.56),
	Vector2(0.52, 0.66),
	Vector2(-0.30, 0.80)
]
const AREA_SPOT_SCALES: Array[float] = [
	0.185, 0.165, 0.175, 0.160,
	0.170, 0.180, 0.165, 0.175,
	0.185, 0.195, 0.170, 0.180
]
const AREA_SPOT_STAGGERS: Array[float] = [
	0.00, 0.05, 0.02, 0.08,
	0.04, 0.01, 0.07, 0.03,
	0.06, 0.02, 0.08, 0.05
]
const AREA_METEOR_FALL_OFFSET := Vector2(105.0, -165.0)
const AREA_CONTAINER_OFFSET := Vector2(0.0, -10.0)

class AreaBoundaryOverlay extends Node2D:
	var attack_radius: float = 110.0
	var impact_points: Array[Vector2] = []
	var meteor_progress: Array[float] = []
	var spot_staggers: Array[float] = []
	var phase: int = 0 # 0=none, 1=telegraph+meteors, 2=explosion
	var phase_progress: float = 0.0
	var phase_elapsed: float = 0.0

	func _draw() -> void:
		if phase == 0 or attack_radius <= 1.0:
			return

		var boundary_alpha := 1.0
		var pulse := 0.5 + 0.5 * sin(phase_elapsed * 14.0)
		if phase == 1:
			boundary_alpha = clampf(phase_progress * 5.0, 0.0, 1.0)
		elif phase == 2:
			boundary_alpha = clampf((1.0 - phase_progress) / 0.24, 0.0, 1.0)

		var fill_alpha := (0.11 + 0.04 * pulse) * boundary_alpha
		if phase == 2 and phase_progress < 0.2:
			fill_alpha = (0.22 - 0.5 * phase_progress) * boundary_alpha
		draw_circle(Vector2.ZERO, attack_radius, Color(0.95, 0.24, 0.04, fill_alpha))

		# Lingkaran batas area serangan (glow luar + garis tegas + garis dalam).
		draw_arc(Vector2.ZERO, attack_radius + 2.0, 0.0, TAU, 64, Color(1.0, 0.34, 0.05, 0.34 * boundary_alpha), 5.5, true)
		var ring_color := Color(1.0, 0.64 + 0.2 * pulse, 0.14, (0.80 + 0.18 * pulse) * boundary_alpha)
		draw_arc(Vector2.ZERO, attack_radius, 0.0, TAU, 64, ring_color, 2.4, true)
		draw_arc(Vector2.ZERO, maxf(4.0, attack_radius - 3.5), 0.0, TAU, 64, Color(1.0, 0.88, 0.38, 0.35 * boundary_alpha), 1.0, true)

		if phase == 1:
			for i in range(impact_points.size()):
				var pt := impact_points[i]
				var mp := meteor_progress[i] if i < meteor_progress.size() else phase_progress
				var target_r := lerpf(15.0, 7.5, mp)
				var spot_alpha := clampf(mp * 3.0 + 0.25, 0.0, 1.0) * boundary_alpha
				draw_circle(pt, target_r, Color(1.0, 0.35, 0.06, 0.14 * spot_alpha))
				draw_arc(pt, target_r, 0.0, TAU, 24, Color(1.0, 0.55, 0.12, 0.72 * spot_alpha), 1.4, true)
				var shadow_r := lerpf(4.0, 14.0, mp * mp)
				_draw_ellipse(pt, shadow_r, shadow_r * 0.45, Color(0.08, 0.02, 0.02, (0.25 + 0.4 * mp) * boundary_alpha))
		elif phase == 2:
			for i in range(impact_points.size()):
				var pt := impact_points[i]
				var stagger := spot_staggers[i] if i < spot_staggers.size() else 0.0
				var local_t := maxf(0.0, phase_elapsed - stagger)
				if local_t < 0.48:
					var wave_t := clampf(local_t / 0.48, 0.0, 1.0)
					var wave_ease := 1.0 - pow(1.0 - wave_t, 2.0)
					var wave_r := lerpf(7.0, 27.0, wave_ease)
					var wave_a := (1.0 - wave_t) * 0.85 * boundary_alpha
					draw_arc(pt, wave_r, 0.0, TAU, 24, Color(1.0, 0.72, 0.20, wave_a), 2.2 * (1.0 - 0.5 * wave_t), true)
				# Bara api naik di sekitar tiap titik ledakan.
				var ember_fade := clampf((1.0 - phase_progress) / 0.3, 0.0, 1.0)
				for e in range(2):
					var phase_seed := float(i * 3 + e * 7)
					var ember_t := fmod(local_t * 1.4 + float(e) * 0.45 + float(i) * 0.13, 1.0)
					var ember_x := pt.x + sin(phase_seed + ember_t * 6.0) * 8.0
					var ember_y := pt.y - 6.0 - ember_t * 32.0
					var ember_a := sin(ember_t * PI) * 0.85 * ember_fade
					draw_circle(Vector2(ember_x, ember_y), 1.8 - 0.8 * ember_t, Color(1.0, 0.76 - 0.35 * ember_t, 0.16, ember_a))

	func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
		var pts := PackedVector2Array()
		var segs := 18
		for s in range(segs):
			var a := TAU * float(s) / float(segs)
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, color)

@export_range(1.0, 20.0, 0.1) var area_attack_interval: float = 5.0
@export_range(10.0, 300.0, 1.0) var area_attack_radius: float = 110.0
@export_range(0, 200, 1) var area_attack_damage: int = 25
@export_range(0.1, 3.0, 0.05) var area_delay_duration: float = 1.0
@export_range(0.1, 3.0, 0.05) var area_effect_duration: float = 1.5

var area_attack_timer: float = 5.0
var area_effect_node: Node2D = null
var area_telegraph_node: Node2D = null
var area_boundary_overlay: AreaBoundaryOverlay = null
var area_meteor_container: Node2D = null
var area_meteors: Array[Sprite2D] = []
var area_meteor_trails: Array[Line2D] = []
var area_explosions: Array[Sprite2D] = []
var area_impact_points: Array[Vector2] = []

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
	_build_area_effects()

func _build_area_effects() -> void:
	area_impact_points.clear()
	for offset in AREA_IMPACT_OFFSETS:
		area_impact_points.append(offset * area_attack_radius)

	# Container fase 1: batas lingkaran area + bayangan target + meteor jatuh.
	area_telegraph_node = get_node_or_null("TelegraphMeteorArea") as Node2D
	if area_telegraph_node == null:
		area_telegraph_node = Node2D.new()
		area_telegraph_node.name = "TelegraphMeteorArea"
		area_telegraph_node.position = AREA_CONTAINER_OFFSET
		area_telegraph_node.z_index = 1
		area_telegraph_node.visible = false
		add_child(area_telegraph_node)

	area_boundary_overlay = AreaBoundaryOverlay.new()
	area_boundary_overlay.name = "BatasArea"
	area_boundary_overlay.attack_radius = area_attack_radius
	area_boundary_overlay.impact_points = area_impact_points.duplicate()
	area_boundary_overlay.spot_staggers = AREA_SPOT_STAGGERS.duplicate()
	area_telegraph_node.add_child(area_boundary_overlay)

	area_meteor_container = Node2D.new()
	area_meteor_container.name = "MeteorContainer"
	area_meteor_container.z_index = 4
	area_telegraph_node.add_child(area_meteor_container)

	var meteor_tex := load(AREA_METEOR_TEXTURE_PATH) as Texture2D
	for i in range(AREA_IMPACT_COUNT):
		var trail := Line2D.new()
		trail.name = "MeteorTrail%d" % (i + 1)
		trail.width = 5.5
		trail.default_color = Color(1.0, 0.55, 0.12, 0.72)
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.25, 0.04, 0.0))
		grad.set_color(1, Color(1.0, 0.85, 0.30, 0.85))
		trail.gradient = grad
		trail.visible = false
		area_meteor_container.add_child(trail)
		area_meteor_trails.append(trail)

		var meteor := Sprite2D.new()
		meteor.name = "Meteor%d" % (i + 1)
		meteor.texture = meteor_tex
		meteor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		meteor.centered = true
		var base_sc := AREA_SPOT_SCALES[i] * 0.88
		meteor.scale = Vector2(base_sc, base_sc)
		meteor.visible = false
		area_meteor_container.add_child(meteor)
		area_meteors.append(meteor)

	# Container fase 2: 12 ledakan duri lava tersebar di dalam batas lingkaran.
	area_effect_node = get_node_or_null("EfekSeranganArea") as Node2D
	if area_effect_node == null:
		return
	area_effect_node.visible = false
	for child in area_effect_node.get_children():
		child.queue_free()

	var explosion_tex := load(AREA_EXPLOSION_TEXTURE_PATH) as Texture2D
	if explosion_tex == null:
		return
	for i in range(AREA_IMPACT_COUNT):
		var explosion := Sprite2D.new()
		explosion.name = "LedakanArea%d" % (i + 1)
		explosion.texture = explosion_tex
		explosion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		explosion.centered = false
		explosion.offset = Vector2(-128, -242)
		explosion.position = area_impact_points[i]
		explosion.z_index = -3 if AREA_IMPACT_OFFSETS[i].y < -0.15 else 0
		var base_sc := AREA_SPOT_SCALES[i]
		explosion.scale = Vector2(base_sc, base_sc)
		explosion.visible = false
		area_effect_node.add_child(explosion)
		area_explosions.append(explosion)

func _process(delta: float) -> void:
	super._process(delta)
	if is_defeated:
		if area_effect_active:
			_end_area_attack()
		return

	if area_phase == AreaPhase.NONE:
		area_attack_timer -= delta
		if area_attack_timer <= 0.0:
			area_attack_timer = area_attack_interval
			_trigger_area_attack()
		return

	area_phase_elapsed += delta
	if area_phase == AreaPhase.TELEGRAPH_METEORS:
		_update_telegraph_meteors()
		if area_phase_elapsed >= area_delay_duration:
			_begin_area_explosion()
	elif area_phase == AreaPhase.EXPLOSION:
		_update_area_explosions()
		if area_phase_elapsed >= area_effect_duration:
			_end_area_attack()

func _physics_process(delta: float) -> void:
	if area_effect_active:
		if is_defeated:
			return
		# Selama serangan area berlangsung (meteor jatuh + ledakan sampai selesai),
		# boss diam total: tidak menyerang jarak dekat ataupun bergerak.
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
	area_phase = AreaPhase.TELEGRAPH_METEORS
	area_phase_elapsed = 0.0
	area_damage_applied = false
	area_took_pose = false

	# Sinkronkan radius/titik jika diedit dari Inspector.
	area_impact_points.clear()
	for offset in AREA_IMPACT_OFFSETS:
		area_impact_points.append(offset * area_attack_radius)
	if area_boundary_overlay:
		area_boundary_overlay.attack_radius = area_attack_radius
		area_boundary_overlay.impact_points = area_impact_points.duplicate()

	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("attack_area"):
		attack_anim_busy = true
		area_took_pose = true
		anim_sprite.play("attack_area")

	if area_effect_node:
		area_effect_node.visible = false
		for exp_sprite in area_explosions:
			exp_sprite.visible = false

	if area_telegraph_node:
		area_telegraph_node.visible = true
	_update_telegraph_meteors()

func _update_telegraph_meteors() -> void:
	var delay_total := maxf(0.05, area_delay_duration)
	var raw_t := clampf(area_phase_elapsed / delay_total, 0.0, 1.0)
	var progress_list: Array[float] = []

	for i in range(AREA_IMPACT_COUNT):
		var start_frac := AREA_SPOT_STAGGERS[i] * 1.4
		var span := maxf(0.35, 0.96 - start_frac)
		var local_t := clampf((raw_t - start_frac) / span, 0.0, 1.0)
		# Mulai sedikit turun pada frame awal agar pergerakan jatuh langsung terbaca.
		var fall_t := local_t * local_t
		progress_list.append(local_t)

		var target := area_impact_points[i]
		var start := target + AREA_METEOR_FALL_OFFSET * (0.94 + 0.08 * float(i % 3))
		var cur_pos := start.lerp(target, fall_t)

		if i < area_meteors.size():
			var m := area_meteors[i]
			m.visible = true
			m.position = cur_pos + Vector2(7.0, -9.0)
			var base_sc := AREA_SPOT_SCALES[i] * 0.88
			var scale_mul := lerpf(0.68, 1.08, fall_t)
			m.scale = Vector2(base_sc * scale_mul, base_sc * scale_mul)
			var glow := 1.0 + 0.28 * fall_t
			var alpha := clampf(local_t * 6.0 + 0.45, 0.0, 1.0)
			m.modulate = Color(glow, 0.92 + 0.15 * fall_t, 0.85, alpha)

		if i < area_meteor_trails.size():
			var tr := area_meteor_trails[i]
			tr.visible = true
			var tail_len := lerpf(16.0, 44.0, local_t)
			var dir_back := (start - target).normalized()
			tr.points = PackedVector2Array([
				cur_pos + dir_back * tail_len,
				cur_pos
			])
			tr.default_color = Color(1.0, 0.6, 0.15, 0.8 * clampf(local_t * 3.0 + 0.3, 0.0, 1.0))

	if area_boundary_overlay:
		area_boundary_overlay.phase = 1
		area_boundary_overlay.phase_progress = raw_t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.meteor_progress = progress_list
		area_boundary_overlay.queue_redraw()

func _begin_area_explosion() -> void:
	if not is_instance_valid(self) or is_defeated:
		_end_area_attack()
		return
	area_phase = AreaPhase.EXPLOSION
	area_phase_elapsed = 0.0

	for m in area_meteors:
		m.visible = false
	for tr in area_meteor_trails:
		tr.visible = false

	if area_effect_node:
		area_effect_node.visible = true
	_update_area_explosions()

	if not area_damage_applied:
		area_damage_applied = true
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null and get_parent():
			player = get_parent().get_node_or_null("Player") as Node2D
		if player and player.has_method("take_damage"):
			if player.global_position.distance_to(global_position) <= area_attack_radius:
				player.take_damage(area_attack_damage)

func _update_area_explosions() -> void:
	var dur := maxf(0.1, area_effect_duration)
	var raw_t := clampf(area_phase_elapsed / dur, 0.0, 1.0)
	var fade_start := maxf(0.45, dur - 0.32)

	for i in range(AREA_IMPACT_COUNT):
		if i >= area_explosions.size():
			break
		var exp_sprite := area_explosions[i]
		var stagger := AREA_SPOT_STAGGERS[i]
		var local_t := area_phase_elapsed - stagger
		if local_t < 0.0:
			exp_sprite.visible = false
			continue

		exp_sprite.visible = true
		exp_sprite.position = area_impact_points[i]
		var base_sc := AREA_SPOT_SCALES[i]
		var sx := 1.0
		var sy := 1.0
		var brightness := 1.0
		var alpha := 1.0

		if local_t < 0.14:
			var pop := clampf(local_t / 0.14, 0.0, 1.0)
			var ease_pop := 1.0 - pow(1.0 - pop, 3.0)
			sx = lerpf(0.38, 1.18, ease_pop)
			sy = lerpf(0.10, 1.28, ease_pop)
			brightness = lerpf(1.60, 1.25, pop)
		elif local_t < 0.28:
			var settle := clampf((local_t - 0.14) / 0.14, 0.0, 1.0)
			sx = lerpf(1.18, 1.0, settle)
			sy = lerpf(1.28, 1.0, settle)
			brightness = lerpf(1.25, 1.02, settle)
		else:
			var flicker := sin(area_phase_elapsed * 22.0 + float(i) * 1.37)
			sx = 1.0 + 0.025 * cos(area_phase_elapsed * 16.0 + float(i))
			sy = 1.0 + 0.045 * flicker
			brightness = 1.0 + 0.08 * flicker

		if area_phase_elapsed > fade_start:
			var fade_t := clampf((area_phase_elapsed - fade_start) / maxf(0.05, dur - fade_start), 0.0, 1.0)
			sy *= lerpf(1.0, 0.35, fade_t)
			sx *= lerpf(1.0, 0.85, fade_t)
			alpha = 1.0 - fade_t

		exp_sprite.scale = Vector2(base_sc * sx, base_sc * sy)
		exp_sprite.modulate = Color(brightness, 0.96 + 0.08 * (brightness - 1.0), 1.0, alpha)

	if area_boundary_overlay:
		area_boundary_overlay.phase = 2
		area_boundary_overlay.phase_progress = raw_t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.queue_redraw()

func _end_area_attack() -> void:
	area_phase = AreaPhase.NONE
	area_phase_elapsed = 0.0
	area_effect_active = false
	area_damage_applied = false

	if area_telegraph_node:
		area_telegraph_node.visible = false
	for m in area_meteors:
		m.visible = false
	for tr in area_meteor_trails:
		tr.visible = false
	if area_boundary_overlay:
		area_boundary_overlay.phase = 0
		area_boundary_overlay.queue_redraw()

	if area_effect_node:
		area_effect_node.visible = false
	for exp_sprite in area_explosions:
		exp_sprite.visible = false

	if area_took_pose:
		area_took_pose = false
		attack_anim_busy = false
		if not is_defeated:
			_play_move_anim(_last_dir, false)

func die() -> void:
	_end_area_attack()
	super.die()

# Serangan jarak dekat Magma Titan: hanya serangan 1 dan 2, berurutan 1 -> 2.
func _get_melee_combo_count() -> int:
	return 2

func _is_area_attack_active() -> bool:
	return area_effect_active
