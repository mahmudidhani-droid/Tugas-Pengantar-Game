extends "res://scripts/logic_boss.gd"
class_name IceGolemBossLevel3

# Boss Level 3 (Ice Golem) - serangan area angin topan es menggantikan serangan bawah.
# Serangan jarak dekat: urutan serangan 1 -> 2 -> 3 (serangan_kanan/kiri 1..3).
# Serangan area: aktif setiap 5 detik sekali dengan batas lingkaran sama seperti
# Boss Level 2 (radius 110 px).
# Fase 1 (area_delay_duration): boss masuk pose serangan_area dan diam di tempat,
# batas lingkaran es menyala + pusaran angin es mulai terkumpul.
# Fase 2 (area_effect_duration): angin topan es raksasa berputar (pusaran_es.png +
# efek_serangan_area.png + shader pusaran + serpihan kristal es) hampir menyentuh
# batas lingkaran area, memberi damage area 1x jika player di dalam batas.

enum AreaPhase {
	NONE,
	TELEGRAPH_TORNADO,
	TORNADO_ACTIVE
}

const ICE_ASSET_DIR := "res://assets/pixel_art_maps_assets_pack/03_frozen_temple/bos_lv3_efek_anim"
const TORNADO_FUNNEL_TEXTURE_PATH := ICE_ASSET_DIR + "/efek_serangan_area.png"
const TORNADO_RING_TEXTURE_PATH := ICE_ASSET_DIR + "/pusaran_es.png"
const TORNADO_SHADER_PATH := "res://scripts/ice_tornado.gdshader"
const ICE_SHARD_COUNT := 18
const AREA_CONTAINER_OFFSET := Vector2(-1.0, 0.0)

class IceBoundaryOverlay extends Node2D:
	var attack_radius: float = 110.0
	var phase: int = 0 # 0=none, 1=telegraph, 2=active tornado
	var phase_progress: float = 0.0
	var phase_elapsed: float = 0.0

	func _draw() -> void:
		if phase == 0 or attack_radius <= 1.0:
			return

		var boundary_alpha := 1.0
		var pulse := 0.5 + 0.5 * sin(phase_elapsed * 13.0)
		if phase == 1:
			boundary_alpha = clampf(phase_progress * 4.5, 0.0, 1.0)
		elif phase == 2:
			boundary_alpha = clampf((1.0 - phase_progress) / 0.22, 0.0, 1.0)

		var fill_alpha := (0.16 + 0.06 * pulse) * boundary_alpha
		if phase == 2:
			fill_alpha = (0.24 + 0.06 * pulse) * boundary_alpha
		draw_circle(Vector2.ZERO, attack_radius, Color(0.12, 0.62, 1.0, fill_alpha))

		# Batas lingkaran area es tebal (glow luar lebar + garis utama tebal + garis dalam).
		draw_arc(Vector2.ZERO, attack_radius + 3.0, 0.0, TAU, 72, Color(0.22, 0.80, 1.0, 0.42 * boundary_alpha), 10.0, true)
		var ring_color := Color(0.50, 0.92 + 0.08 * pulse, 1.0, (0.90 + 0.10 * pulse) * boundary_alpha)
		draw_arc(Vector2.ZERO, attack_radius, 0.0, TAU, 72, ring_color, 4.5, true)
		draw_arc(Vector2.ZERO, maxf(4.0, attack_radius - 6.0), 0.0, TAU, 72, Color(0.86, 0.98, 1.0, 0.55 * boundary_alpha), 2.2, true)

		if phase == 1:
			# Pengumpulan energi: aliran angin es tebal tersedot spiral masuk ke boss.
			var stream_count := 14
			for s in range(stream_count):
				var base_ang := TAU * float(s) / float(stream_count) - phase_elapsed * 4.6
				var inward_t := fmod(phase_progress * 1.8 + float(s) * (1.0 / float(stream_count)), 1.0)
				var r_outer := lerpf(attack_radius * 0.98, attack_radius * 0.18, inward_t)
				var r_inner := maxf(8.0, r_outer - 38.0)
				var fade := sin(inward_t * PI) * boundary_alpha
				var pts := PackedVector2Array()
				for seg in range(7):
					var f := float(seg) / 6.0
					var rr := lerpf(r_outer, r_inner, f)
					var aa := base_ang + 0.62 * f
					pts.append(Vector2(cos(aa), sin(aa)) * rr)
				draw_polyline(pts, Color(0.30, 0.78, 1.0, 0.55 * fade), 9.0, true)
				draw_polyline(pts, Color(0.80, 0.97, 1.0, 0.95 * fade), 4.0, true)

			# Cincin energi menyusut berlapis ke arah boss.
			for c in range(3):
				var ct := fmod(phase_progress * 1.5 + float(c) / 3.0, 1.0)
				var cr := lerpf(attack_radius * 0.92, 14.0, ct)
				draw_arc(Vector2.ZERO, cr, 0.0, TAU, 56, Color(0.62, 0.94, 1.0, 0.75 * sin(ct * PI) * boundary_alpha), 5.0, true)

			# Inti energi es bersinar di tengah (makin besar & terang menjelang topan).
			var core_r := lerpf(10.0, 34.0, phase_progress) + 3.0 * pulse
			draw_circle(Vector2(0, -6), core_r * 1.6, Color(0.25, 0.75, 1.0, 0.22 * boundary_alpha))
			draw_circle(Vector2(0, -6), core_r, Color(0.55, 0.92, 1.0, 0.45 * boundary_alpha))
			draw_circle(Vector2(0, -6), core_r * 0.45, Color(0.95, 1.0, 1.0, 0.75 * boundary_alpha))

			# Serpihan es tersedot masuk.
			for k in range(12):
				var kt := fmod(phase_progress * 2.0 + float(k) / 12.0, 1.0)
				var kr := lerpf(attack_radius * 0.95, 16.0, kt)
				var ka := TAU * float(k) / 12.0 + phase_elapsed * 3.2 + kt * 1.4
				_draw_ice_shard(Vector2(cos(ka), sin(ka)) * kr, ka + PI * 0.5, 6.5, Color(0.85, 0.98, 1.0, 0.95 * sin(kt * PI) * boundary_alpha))
		elif phase == 2:
			# Gelombang kejut es saat topan aktif + pita angin berputar hampir menyentuh batas area.
			if phase_elapsed < 0.42:
				var wave_t := clampf(phase_elapsed / 0.42, 0.0, 1.0)
				var wave_r := lerpf(attack_radius * 0.25, attack_radius * 0.98, 1.0 - pow(1.0 - wave_t, 2.0))
				draw_arc(Vector2.ZERO, wave_r, 0.0, TAU, 56, Color(0.76, 0.98, 1.0, (1.0 - wave_t) * 0.9 * boundary_alpha), 8.0, true)

			# Pita angin topan berputar tebal berlapis.
			for band in range(5):
				var band_r := attack_radius * (0.38 + 0.13 * float(band))
				var spin := -phase_elapsed * (9.0 - float(band) * 1.0) + float(band) * 1.3
				var w_outer := 9.0 - float(band) * 0.6
				draw_arc(Vector2.ZERO, band_r, spin, spin + PI * 0.85, 28, Color(0.30, 0.78, 1.0, 0.50 * boundary_alpha), w_outer, true)
				draw_arc(Vector2.ZERO, band_r, spin, spin + PI * 0.85, 28, Color(0.86, 0.98, 1.0, 0.85 * boundary_alpha), w_outer * 0.45, true)
				draw_arc(Vector2.ZERO, band_r, spin + PI, spin + PI * 1.8, 28, Color(0.40, 0.85, 1.0, 0.45 * boundary_alpha), w_outer * 0.8, true)

			# Serpihan kristal es berputar cepat di sekeliling batas topan.
			for k in range(ICE_SHARD_COUNT):
				var orbit_r := attack_radius * (0.54 + 0.39 * (0.5 + 0.5 * sin(float(k) * 1.7 + phase_elapsed * 2.6)))
				var ang := TAU * float(k) / float(ICE_SHARD_COUNT) - phase_elapsed * (5.6 + float(k % 3) * 0.9)
				var pos := Vector2(cos(ang), sin(ang)) * orbit_r
				pos.y -= 8.0 + sin(phase_elapsed * 8.0 + float(k)) * 6.0
				_draw_ice_shard(pos, ang + PI * 0.5, 7.0 + float(k % 3) * 2.0, Color(0.82, 0.98, 1.0, 0.95 * boundary_alpha))

	func _draw_ice_shard(center: Vector2, rot: float, sz: float, col: Color) -> void:
		var fwd := Vector2(cos(rot), sin(rot))
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([
			center + fwd * sz,
			center + side * (sz * 0.42),
			center - fwd * (sz * 0.85),
			center - side * (sz * 0.42)
		])
		draw_colored_polygon(pts, col)

@export_range(1.0, 20.0, 0.1) var area_attack_interval: float = 5.0
@export_range(10.0, 300.0, 1.0) var area_attack_radius: float = 110.0
@export_range(0, 200, 1) var area_attack_damage: int = 25
@export_range(0.1, 3.0, 0.05) var area_delay_duration: float = 0.85
@export_range(0.1, 3.0, 0.05) var area_effect_duration: float = 1.65

var area_attack_timer: float = 5.0
var area_effect_node: Node2D = null
var area_telegraph_node: Node2D = null
var area_boundary_overlay: IceBoundaryOverlay = null
var area_tornado_ring: Sprite2D = null
var area_tornado_ring2: Sprite2D = null
var area_tornado_funnel: Sprite2D = null
var area_tornado_top_veil: Sprite2D = null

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
	_build_area_tornado()

func _build_area_tornado() -> void:
	area_telegraph_node = get_node_or_null("TelegraphTornadoArea") as Node2D
	if area_telegraph_node == null:
		area_telegraph_node = Node2D.new()
		area_telegraph_node.name = "TelegraphTornadoArea"
		area_telegraph_node.position = AREA_CONTAINER_OFFSET
		area_telegraph_node.z_index = 1
		area_telegraph_node.visible = false
		add_child(area_telegraph_node)

	area_boundary_overlay = IceBoundaryOverlay.new()
	area_boundary_overlay.name = "BatasArea"
	area_boundary_overlay.attack_radius = area_attack_radius
	area_telegraph_node.add_child(area_boundary_overlay)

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

	var tornado_shader := load(TORNADO_SHADER_PATH) as Shader
	var tornado_mat: ShaderMaterial = null
	if tornado_shader:
		tornado_mat = ShaderMaterial.new()
		tornado_mat.shader = tornado_shader

	# 1. Cincin pusaran angin topan es berputar penuh hampir menyentuh batas area.
	var ring_tex := load(TORNADO_RING_TEXTURE_PATH) as Texture2D
	if ring_tex:
		var ring := Sprite2D.new()
		ring.name = "PusaranEs"
		ring.texture = ring_tex
		ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ring.centered = true
		ring.z_index = -3
		ring.visible = false
		area_effect_node.add_child(ring)
		area_tornado_ring = ring

		# Cincin pusaran kedua berlawanan arah agar putaran topan terlihat lebih tebal & padat.
		var ring2 := Sprite2D.new()
		ring2.name = "PusaranEs2"
		ring2.texture = ring_tex
		ring2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ring2.centered = true
		ring2.flip_h = true
		ring2.z_index = -3
		ring2.visible = false
		area_effect_node.add_child(ring2)
		area_tornado_ring2 = ring2

	# 2. Corong angin topan es utama (efek_serangan_area.png) selebar hampir menyentuh batas.
	var funnel_tex := load(TORNADO_FUNNEL_TEXTURE_PATH) as Texture2D
	if funnel_tex:
		var funnel := Sprite2D.new()
		funnel.name = "TopanEsUtama"
		funnel.texture = funnel_tex
		funnel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		funnel.centered = true
		funnel.position = Vector2(0.0, -14.0)
		funnel.z_index = -2
		if tornado_mat:
			funnel.material = tornado_mat
		funnel.visible = false
		area_effect_node.add_child(funnel)
		area_tornado_funnel = funnel

		# Lapisan pusaran kabut es depan transparan agar boss terlihat menyatu di dalam topan.
		var veil := Sprite2D.new()
		veil.name = "TopanEsDepan"
		veil.texture = funnel_tex
		veil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		veil.centered = true
		veil.flip_h = true
		veil.position = Vector2(0.0, -8.0)
		veil.z_index = 1
		if tornado_mat:
			var veil_mat := tornado_mat.duplicate() as ShaderMaterial
			veil_mat.set_shader_parameter("swirl_speed", -13.5)
			veil_mat.set_shader_parameter("swirl_strength", 0.03)
			veil.material = veil_mat
		veil.visible = false
		area_effect_node.add_child(veil)
		area_tornado_top_veil = veil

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
	if area_phase == AreaPhase.TELEGRAPH_TORNADO:
		_update_telegraph_tornado()
		if area_phase_elapsed >= area_delay_duration:
			_begin_tornado_active()
	elif area_phase == AreaPhase.TORNADO_ACTIVE:
		_update_tornado_active(delta)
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
	area_phase = AreaPhase.TELEGRAPH_TORNADO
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
	if area_tornado_ring:
		area_tornado_ring.visible = false
	if area_tornado_ring2:
		area_tornado_ring2.visible = false
	if area_tornado_funnel:
		area_tornado_funnel.visible = false
	if area_tornado_top_veil:
		area_tornado_top_veil.visible = false

	if area_telegraph_node:
		area_telegraph_node.visible = true
	_update_telegraph_tornado()

func _update_telegraph_tornado() -> void:
	var delay_total := maxf(0.05, area_delay_duration)
	var raw_t := clampf(area_phase_elapsed / delay_total, 0.0, 1.0)
	if area_boundary_overlay:
		area_boundary_overlay.phase = 1
		area_boundary_overlay.phase_progress = raw_t
		area_boundary_overlay.phase_elapsed = area_phase_elapsed
		area_boundary_overlay.queue_redraw()

func _begin_tornado_active() -> void:
	if not is_instance_valid(self) or is_defeated:
		_end_area_attack()
		return
	area_phase = AreaPhase.TORNADO_ACTIVE
	area_phase_elapsed = 0.0

	if area_effect_node:
		area_effect_node.visible = true
	if area_tornado_ring:
		area_tornado_ring.visible = true
		area_tornado_ring.rotation = 0.0
	if area_tornado_ring2:
		area_tornado_ring2.visible = true
		area_tornado_ring2.rotation = 0.0
	if area_tornado_funnel:
		area_tornado_funnel.visible = true
	if area_tornado_top_veil:
		area_tornado_top_veil.visible = true

	_update_tornado_active(0.0)

	if not area_damage_applied:
		area_damage_applied = true
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null and get_parent():
			player = get_parent().get_node_or_null("Player") as Node2D
		if player and player.has_method("take_damage"):
			if player.global_position.distance_to(global_position) <= area_attack_radius:
				player.take_damage(area_attack_damage)

func _update_tornado_active(delta: float) -> void:
	var dur := maxf(0.1, area_effect_duration)
	var raw_t := clampf(area_phase_elapsed / dur, 0.0, 1.0)
	var fade_start := maxf(0.45, dur - 0.30)

	# Skala dasar dirancang supaya diameter angin topan es hampir menyentuh batas area (~92% diameter).
	var target_ring_scale := (area_attack_radius * 1.88) / 244.0
	var target_funnel_scale := (area_attack_radius * 1.84) / 244.0

	var env := 1.0
	var alpha := 1.0
	if area_phase_elapsed < 0.16:
		var pop := clampf(area_phase_elapsed / 0.16, 0.0, 1.0)
		env = lerpf(0.28, 1.04, 1.0 - pow(1.0 - pop, 3.0))
		alpha = lerpf(0.35, 1.0, pop)
	elif area_phase_elapsed < 0.28:
		var settle := clampf((area_phase_elapsed - 0.16) / 0.12, 0.0, 1.0)
		env = lerpf(1.04, 1.0, settle)
	elif area_phase_elapsed > fade_start:
		var fade_t := clampf((area_phase_elapsed - fade_start) / maxf(0.05, dur - fade_start), 0.0, 1.0)
		env = lerpf(1.0, 0.45, fade_t)
		alpha = 1.0 - fade_t

	if area_tornado_ring:
		area_tornado_ring.rotation -= delta * 7.8
		var ring_pulse := 1.0 + 0.025 * sin(area_phase_elapsed * 18.0)
		var r_sc := target_ring_scale * env * ring_pulse
		area_tornado_ring.scale = Vector2(r_sc, r_sc)
		area_tornado_ring.modulate = Color(1.08, 1.08, 1.12, 1.0 * alpha)

	if area_tornado_ring2:
		area_tornado_ring2.rotation += delta * 5.2
		var r2_sc := target_ring_scale * 0.80 * env * (1.0 + 0.03 * cos(area_phase_elapsed * 16.0))
		area_tornado_ring2.scale = Vector2(r2_sc, r2_sc)
		area_tornado_ring2.modulate = Color(1.0, 1.0, 1.0, 0.75 * alpha)

	if area_tornado_funnel:
		var sway_x := 1.0 + 0.04 * sin(area_phase_elapsed * 19.0)
		var sway_y := 1.0 + 0.05 * cos(area_phase_elapsed * 15.0)
		area_tornado_funnel.scale = Vector2(target_funnel_scale * env * sway_x, target_funnel_scale * env * sway_y)
		area_tornado_funnel.position = Vector2(sin(area_phase_elapsed * 22.0) * 2.5, -14.0)
		area_tornado_funnel.modulate = Color(1.12, 1.12, 1.18, 1.0 * alpha)

	if area_tornado_top_veil:
		var v_sway_x := 1.0 + 0.05 * cos(area_phase_elapsed * 21.0)
		var v_sway_y := 1.0 + 0.04 * sin(area_phase_elapsed * 17.0)
		area_tornado_top_veil.scale = Vector2(target_funnel_scale * 0.96 * env * v_sway_x, target_funnel_scale * 0.90 * env * v_sway_y)
		area_tornado_top_veil.position = Vector2(cos(area_phase_elapsed * 20.0) * 3.0, -8.0)
		area_tornado_top_veil.modulate = Color(1.15, 1.15, 1.2, 0.58 * alpha)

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
	if area_boundary_overlay:
		area_boundary_overlay.phase = 0
		area_boundary_overlay.queue_redraw()

	if area_effect_node:
		area_effect_node.visible = false
	if area_tornado_ring:
		area_tornado_ring.visible = false
	if area_tornado_ring2:
		area_tornado_ring2.visible = false
	if area_tornado_funnel:
		area_tornado_funnel.visible = false
	if area_tornado_top_veil:
		area_tornado_top_veil.visible = false

	if area_took_pose:
		area_took_pose = false
		attack_anim_busy = false
		if not is_defeated:
			_play_move_anim(_last_dir, false)

func die() -> void:
	_end_area_attack()
	super.die()

# Hapus serangan bawah: seluruh serangan jarak dekat memakai kombo 1 -> 2 -> 3.
func _start_attack_sequence(target: Node2D) -> void:
	_play_attack_sequence(target)

func _is_area_attack_active() -> bool:
	return area_effect_active
