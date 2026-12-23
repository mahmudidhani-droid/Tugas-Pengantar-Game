extends Node2D

const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const SKIN_TINT_SHADER := preload("res://scripts/skin_attack_tint.gdshader")
const WEAPON_ATTACKS := {
	"weapon_iron": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/iron_sword_efek.png"), "color": Color(0.68, 0.84, 1.0), "size_px": 84.0},
	"weapon_flame": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/flame_sword_efek.png"), "color": Color(1.0, 0.42, 0.12), "size_px": 100.0},
	"weapon_frost": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/frost_sword_efek.png"), "color": Color(0.55, 0.9, 1.0), "size_px": 98.0},
	"weapon_holy": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/holy_sword_efek.png"), "color": Color(1.0, 0.86, 0.4), "size_px": 104.0},
	"weapon_thunder": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/thunder_sword_efek.png"), "color": Color(0.78, 0.35, 1.0), "size_px": 100.0},
	"loot_algorithm_sword": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/algorithm_sword_efek.png"), "color": Color(0.27, 1.0, 0.83), "size_px": 94.0},
	"loot_xor_staff": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/xor_staff_efek.png"), "color": Color(0.72, 0.55, 1.0), "size_px": 88.0},
	"loot_and_spear": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/and_spear_efek.png"), "color": Color(0.36, 0.78, 1.0), "size_px": 110.0},
	"loot_nor_sword": {"texture": preload("res://assets/shop_inventory_hero_pack/DungeonOfLogic_Shop_Assets/02_Weapons/weapon_efek/nor_sword_efek.png"), "color": Color(1.0, 0.68, 0.39), "size_px": 106.0}
}

# Anchor senjata per kelas pose, memakai kotak sprite yang terlihat pada frame saat ini (art menghadap kanan).
# Nilai hand/angle/length diukur dari frame pack toko: pegangan sisi 0.62/0.73, bilah +34 derajat, panjang 0.36 tinggi badan.
const WEAPON_LAYOUT := {
	&"side": {"hand": Vector2(0.60, 0.73), "angle": 34.0, "length": 0.38, "behind": false},
	&"front": {"hand": Vector2(0.46, 0.66), "angle": 28.0, "length": 0.42, "behind": false},
	&"back": {"hand": Vector2(0.54, 0.70), "angle": 28.0, "length": 0.42, "behind": true},
	&"fly": {"hand": Vector2(0.58, 0.72), "angle": 34.0, "length": 0.38, "behind": false},
	&"attack_side": {"hand": Vector2(0.63, 0.56), "angle": 4.0, "length": 0.42, "behind": false},
	&"attack_front": {"hand": Vector2(0.48, 0.64), "angle": 32.0, "length": 0.42, "behind": false},
	&"attack_back": {"hand": Vector2(0.56, 0.54), "angle": -60.0, "length": 0.40, "behind": true}
}
const WEAPON_BLADE_SCALE := 1.38
const WEAPON_GRIP_FRACTION := 0.12
const WEAPON_ICON_SPAN := 1.15
const WEAPON_ICON_ANGLE := -52.0
const WEAPON_SWING_START := -68.0
const WEAPON_SWING_END := 12.0
const WEAPON_BEHIND_Z_INDEX := -3
# Titik pegangan dan ujung bilah relatif terhadap ukuran ikon asli.
const ICON_GRIPS := {
	"iron_sword.png": [Vector2(0.23, 0.84), Vector2(0.94, 0.04)],
	"flame_sword.png": [Vector2(0.19, 0.79), Vector2(0.77, 0.16)],
	"frost_sword.png": [Vector2(0.20, 0.82), Vector2(0.95, 0.05)],
	"holy_sword.png": [Vector2(0.18, 0.85), Vector2(0.87, 0.13)],
	"thunder_sword.png": [Vector2(0.19, 0.83), Vector2(0.85, 0.13)],
	"05_Equipment_and_Accessories_sprite_002.png": [Vector2(0.23, 0.78), Vector2(0.92, 0.06)],
	"05_Equipment_and_Accessories_sprite_004.png": [Vector2(0.21, 0.79), Vector2(0.71, 0.07)],
	"05_Equipment_and_Accessories_sprite_009.png": [Vector2(0.22, 0.81), Vector2(0.91, 0.06)],
	"05_Equipment_and_Accessories_sprite_010.png": [Vector2(0.24, 0.78), Vector2(0.86, 0.07)]
}

static var _spark_texture: Texture2D

@export var unarmed_effect: Texture2D
@export var slash_effect: Texture2D
@export var thrust_effect: Texture2D
@export var cast_effect: Texture2D

var skin_effect_material: ShaderMaterial

var weapon_pose: Dictionary = {}
var weapon_base_angle := 0.0
var weapon_icon_angle := WEAPON_ICON_ANGLE
var weapon_icon_offset := Vector2.ZERO
var weapon_icon_length := 1.0
var weapon_blade_px := 16.0
var swing_degrees := 0.0
var swing_mirrored := false

var _impact: Node2D

@onready var effect: Sprite2D = $Effect
@onready var default_effect_material: Material = effect.material
@onready var grip: Node2D = $Grip
@onready var weapon_sprite: Sprite2D = $Grip/Weapon

func set_weapon_pose(pose: Dictionary) -> void:
	# Dipanggil pemain setiap frame; posisi senjata selalu mengikuti titik pegangan pada frame animasi.
	weapon_pose = pose.duplicate()
	position = pose.get("hand", Vector2.ZERO)
	weapon_base_angle = float(pose.get("angle", WEAPON_ICON_ANGLE))
	weapon_blade_px = maxf(float(pose.get("length", 16.0)) * WEAPON_BLADE_SCALE, 5.0)
	swing_mirrored = bool(pose.get("faces_left", false))
	if weapon_sprite != null:
		weapon_sprite.z_index = WEAPON_BEHIND_Z_INDEX if bool(pose.get("behind", false)) else 0
		_apply_weapon_transform()

func current_swing_angle() -> float:
	return weapon_base_angle + swing_degrees

func blade_tip_local() -> Vector2:
	var angle := deg_to_rad(current_swing_angle())
	return Vector2(cos(angle), sin(angle)) * weapon_blade_px

func _apply_weapon_transform() -> void:
	if weapon_sprite == null or weapon_sprite.texture == null:
		return
	weapon_sprite.position = Vector2.ZERO
	weapon_sprite.rotation_degrees = current_swing_angle() - weapon_icon_angle
	weapon_sprite.scale = Vector2.ONE * (weapon_blade_px / weapon_icon_length)
	weapon_sprite.offset = weapon_icon_offset

func _set_weapon_sprite(weapon: Dictionary) -> void:
	var texture: Texture2D = weapon.get("icon")
	weapon_sprite.visible = texture != null
	if weapon_sprite.texture == texture:
		return
	weapon_sprite.texture = texture
	if texture == null:
		return
	var size := texture.get_size()
	var points: Array = ICON_GRIPS.get(texture.resource_path.get_file(), [])
	if not points.is_empty():
		var grip_point: Vector2 = points[0] * size
		var blade: Vector2 = points[1] * size - grip_point
		weapon_icon_length = blade.length()
		weapon_icon_angle = rad_to_deg(blade.angle())
		weapon_icon_offset = size * 0.5 - grip_point
	else:
		weapon_icon_angle = float(weapon.get("sprite_angle", WEAPON_ICON_ANGLE))
		weapon_icon_length = maxf(maxf(size.x, size.y) * WEAPON_ICON_SPAN, 1.0)
		weapon_icon_offset = Vector2.from_angle(deg_to_rad(weapon_icon_angle)) * weapon_icon_length * (0.5 - WEAPON_GRIP_FRACTION)
	_apply_weapon_transform()
	weapon_sprite.reset_physics_interpolation()

func _apply_swing(progress: float) -> void:
	var swing := lerpf(WEAPON_SWING_START, WEAPON_SWING_END, clampf(progress, 0.0, 1.0))
	swing_degrees = -swing if swing_mirrored else swing
	_apply_weapon_transform()

func play(weapon: Dictionary, direction: Vector2, duration: float, tint: Color = Color.WHITE) -> Tween:
	_clear_impact()
	var weapon_attack := _get_weapon_attack(weapon)
	var attack_motion := int(weapon.get("attack_motion", LOOT_TABLE.AttackMotion.UNARMED if weapon.is_empty() else LOOT_TABLE.AttackMotion.SLASH))
	var attack_duration := maxf(duration, 0.05)
	var forward := direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT

	swing_degrees = 0.0
	_set_weapon_sprite(weapon)
	_apply_weapon_transform()

	effect.visible = true
	effect.modulate = Color(1.0, 1.0, 1.0, 1.0)
	effect.rotation = forward.angle()
	effect.flip_h = false
	effect.flip_v = forward.x < -0.1
	effect.material = default_effect_material
	var arc_lift := Vector2(0.0, -7.0) if absf(forward.x) >= absf(forward.y) else Vector2.ZERO
	var effect_offset := forward * maxf(weapon_blade_px * 0.45, 8.0) + arc_lift
	effect.position = effect_offset
	if weapon_attack.is_empty() and tint != Color.WHITE:
		if skin_effect_material == null:
			skin_effect_material = ShaderMaterial.new()
			skin_effect_material.shader = SKIN_TINT_SHADER
		skin_effect_material.set_shader_parameter(&"effect_color", tint)
		effect.material = skin_effect_material

	var animation := create_tween().set_parallel()
	if not weapon_attack.is_empty():
		effect.texture = weapon_attack["texture"]
		var texture_size := effect.texture.get_size()
		var target_scale := float(weapon_attack["size_px"]) / maxf(texture_size.x, texture_size.y)
		effect.scale = Vector2.ONE * target_scale * 0.82
		var impact_position := forward * maxf(weapon_blade_px * 0.95, 18.0)
		match attack_motion:
			LOOT_TABLE.AttackMotion.THRUST:
				effect.position = impact_position
				animation.tween_method(_apply_thrust.bind(forward.angle()), 0.0, 1.0, attack_duration)
				animation.tween_property(effect, "position", impact_position + forward * 7.0, attack_duration * 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			LOOT_TABLE.AttackMotion.CAST:
				effect.position = forward * maxf(weapon_blade_px + 5.0, 24.0)
				effect.scale = Vector2.ONE * target_scale * 0.5
				impact_position = effect.position
				animation.tween_property(effect, "rotation", effect.rotation + 0.6, attack_duration)
			_:
				animation.tween_method(_apply_swing, 0.0, 1.0, attack_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animation.tween_property(effect, "scale", Vector2.ONE * target_scale, attack_duration * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		animation.tween_property(effect, "scale", Vector2.ONE * target_scale * 0.92, attack_duration * 0.35).from(Vector2.ONE * target_scale).set_delay(attack_duration * 0.25)
		animation.tween_property(effect, "modulate:a", 0.0, attack_duration * 0.35).set_delay(attack_duration * 0.65)
		_spawn_weapon_impact(weapon_attack, attack_duration, impact_position, forward)
	else:
		match attack_motion:
			LOOT_TABLE.AttackMotion.SLASH:
				effect.texture = slash_effect
				effect.scale = Vector2.ONE * 0.92
				effect.position = effect_offset
				animation.tween_method(_apply_swing, 0.0, 1.0, attack_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			LOOT_TABLE.AttackMotion.THRUST:
				effect.texture = thrust_effect
				effect.scale = Vector2.ONE * 0.7
				effect.position = forward * maxf(weapon_blade_px * 0.95, 18.0)
				animation.tween_method(_apply_swing, 0.0, 0.35, attack_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			LOOT_TABLE.AttackMotion.CAST:
				effect.texture = cast_effect
				effect.scale = Vector2.ONE * 0.4
				effect.position = forward * maxf(weapon_blade_px, 20.0)
				animation.tween_property(effect, "scale", Vector2.ONE * 0.88, attack_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			LOOT_TABLE.AttackMotion.UNARMED:
				# Skin/hero attack frames already provide their hit effect; don't add a generic orb.
				effect.visible = false
		animation.tween_property(effect, "modulate:a", 0.0, attack_duration)
	show()
	return animation

func _apply_thrust(progress: float, facing_angle: float) -> void:
	var angle_to_target := angle_difference(deg_to_rad(weapon_base_angle), facing_angle)
	swing_degrees = rad_to_deg(angle_to_target) * sin(progress * PI)
	_apply_weapon_transform()

func show_equipped_weapon(weapon: Dictionary) -> void:
	# Senjata tetap di tangan setelah serangan selesai; pose sudah disetel pemain lewat set_weapon_pose.
	_clear_impact()
	swing_degrees = 0.0
	_set_weapon_sprite(weapon)
	_apply_weapon_transform()
	effect.visible = false
	effect.modulate = Color.WHITE
	visible = weapon_sprite.visible

func _get_weapon_attack(weapon: Dictionary) -> Dictionary:
	var weapon_id := String(weapon.get("shop_id", weapon.get("loot_id", "")))
	if weapon_id.is_empty() and not weapon.is_empty():
		# Inventaris lama bisa menyimpan nama senjata tanpa ID.
		var weapon_name := String(weapon.get("name", ""))
		for item_id in WEAPON_ATTACKS:
			if SHOP_ITEM_DATABASE.get_weapon(item_id).get("name") == weapon_name:
				weapon_id = item_id
				break
	return WEAPON_ATTACKS.get(weapon_id, {})

func _clear_impact() -> void:
	if _impact != null:
		_impact.hide()
		_impact.queue_free()
		_impact = null

func _spawn_weapon_impact(attack_data: Dictionary, duration: float, impact_position: Vector2, forward: Vector2) -> void:
	var impact_color: Color = attack_data["color"]
	var flash_texture: Texture2D = attack_data["texture"]
	var flash_unit := float(attack_data["size_px"]) * 0.35 / maxf(flash_texture.get_width(), flash_texture.get_height())
	_impact = Node2D.new()
	_impact.position = impact_position
	add_child(_impact)

	var flash := Sprite2D.new()
	flash.name = "ElementalImpactFlash"
	flash.texture = flash_texture
	flash.rotation = forward.angle()
	flash.flip_v = forward.x < -0.1
	flash.scale = Vector2.ONE * flash_unit
	flash.modulate = Color(impact_color.r, impact_color.g, impact_color.b, 0.85)
	_impact.add_child(flash)
	var flash_tween := flash.create_tween().set_parallel(true)
	flash_tween.tween_property(flash, "scale", Vector2.ONE * (flash_unit * 2.0), duration * 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_property(flash, "modulate:a", 0.0, duration * 0.5).set_delay(duration * 0.12)
	flash_tween.finished.connect(flash.queue_free)

	var particles := CPUParticles2D.new()
	particles.name = "ElementalImpactParticles"
	particles.texture = _get_spark_texture()
	particles.amount = 7
	particles.lifetime = minf(0.18, duration * 0.6)
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = forward
	particles.spread = 65.0
	particles.initial_velocity_min = 38.0
	particles.initial_velocity_max = 78.0
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 0.9
	particles.color = impact_color
	_impact.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)

func _get_spark_texture() -> Texture2D:
	if _spark_texture != null:
		return _spark_texture
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(8):
			var distance := Vector2(x - 3.5, y - 3.5).length()
			var alpha := clampf(1.0 - distance / 4.0, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_spark_texture = ImageTexture.create_from_image(image)
	return _spark_texture
