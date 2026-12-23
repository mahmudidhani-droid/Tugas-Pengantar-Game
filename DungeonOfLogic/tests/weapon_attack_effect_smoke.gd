extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const EFFECT_FILES := {
	"weapon_iron": "iron_sword_efek.png",
	"weapon_flame": "flame_sword_efek.png",
	"weapon_frost": "frost_sword_efek.png",
	"weapon_holy": "holy_sword_efek.png",
	"weapon_thunder": "thunder_sword_efek.png"
}
const LOOT_EFFECT_FILES := {
	"loot_algorithm_sword": "algorithm_sword_efek.png",
	"loot_xor_staff": "xor_staff_efek.png",
	"loot_and_spear": "and_spear_efek.png",
	"loot_nor_sword": "nor_sword_efek.png"
}

var _player: Player
var _attack_visual: Node2D
var _effect: Sprite2D
var _hero_effect: Sprite2D
var _weapon_sprite: Sprite2D
var _gui := false
var _debug_save := false
var _debug_dumped := false
var _facing_hand := {}
var _facing_blade_left := {}
var _screen_scale := Vector2.ONE
var _screen_offset := Vector2.ZERO
var _screen_map_ready := false
var _screen_map_failed := false
var _screen_map_attempts := 0
var _roi := Rect2i()
var _failed := false

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_player = PLAYER_SCENE.instantiate()
	get_tree().root.add_child(_player)
	_player.attack_sfx.stream = null
	await get_tree().process_frame
	_attack_visual = _player.get_node("AttackVisual")
	_effect = _attack_visual.get_node("Effect")
	_hero_effect = _player.get_node("HeroEffect")
	_weapon_sprite = _attack_visual.get_node("Grip/Weapon")
	_gui = DisplayServer.get_name() != "headless"
	_player.position = get_viewport().get_visible_rect().size * 0.5

	await _check_direct_play()
	await _check_hero_rule()
	await _check_hero_overlay_rule()
	await _check_skin_rule()
	await _check_catalog_loadout()
	if _failed:
		return

	print("PASS: efek senjata menempel di tangan pada frame animasi (kanan/kiri tercermin), efek bawaan karakter tersembunyi saat senjata dipakai dan tampil saat tanpa senjata, efek senjata berakhir bersama pose serangan")
	_player.queue_free()
	get_tree().quit(0)

# --- Bagian 1: AttackVisual langsung (partikel impact + arah tanpa mirror container).
func _check_direct_play() -> void:
	for weapon_id in EFFECT_FILES:
		var weapon: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id].duplicate(true)
		weapon["shop_id"] = weapon_id
		weapon["icon"] = load(String(weapon["icon"]))
		weapon["attack_motion"] = LOOT_TABLE.AttackMotion.SLASH
		for facing in [Vector2.RIGHT, Vector2.LEFT]:
			_player.facing_direction = facing
			var tween: Tween = _attack_visual.play(weapon, facing, 0.2)
			if _effect.texture == null or not _effect.texture.resource_path.ends_with(EFFECT_FILES[weapon_id]):
				_fail("Efek elemental salah untuk %s" % weapon_id)
				return
			if _attack_visual.scale != Vector2.ONE or absf(_attack_visual.rotation) > 0.001:
				_fail("AttackVisual dipakai untuk mirror arah; arah harus dari pose senjata (%s)" % weapon_id)
				return
			if _attack_visual.find_children("ElementalImpactParticles", "CPUParticles2D", true, false).is_empty():
				_fail("Partikel impact elemental tidak dibuat untuk %s" % weapon_id)
				return
			await tween.finished
			_attack_visual.hide()


# --- Bagian 2: aturan final chiko pada jalur playable hero.
func _check_hero_rule() -> void:
	_player.active_hero_animations = PLAYABLE_HERO_DATABASE.get_angel_animation_frames()
	if _player.active_hero_animations == null:
		_fail("Animasi serangan playable hero tidak bisa dimuat")
		return
	_player.active_playable_hero_id = PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID
	_player.active_skin_id = ""

	# TANPA SENJATA: efek serangan asli karakter tampil seperti biasa, tidak ada senjata yang digambar.
	_player.equipped_weapon = ""
	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	_player.facing_direction = Vector2.RIGHT
	_player.perform_attack()
	if _player.attack_animation == null:
		_fail("Serangan hero tanpa senjata tidak memicu animasi serangan")
		return
	if _weapon_sprite.visible:
		_fail("TANPA SENJATA: sprite senjata masih digambar")
		return
	if not _attack_visual.visible or _effect.visible:
		_fail("TANPA SENJATA: efek bulat generik masih tampil atau serangan tidak aktif")
		return
	var overlay_data: bool = _player.active_hero_animations.has_animation(&"attack_effects")
	print("RULE_UNARMED_OK visual_aktif=%s efek_bulat=%s overlay_bawaan_data=%s weapon_visible=%s" % [_attack_visual.visible, _effect.visible, overlay_data, _weapon_sprite.visible])
	if _gui:
		await get_tree().create_timer(0.1).timeout
		await _capture("hero_unarmed", Vector2.RIGHT, 0.0)
	await _player.attack_animation.finished

	# MEMAKAI SENJATA: efek senjata menggantikan efek bawaan, senjata menempel di tangan.
	for weapon_id in EFFECT_FILES:
		var weapon := _equip(weapon_id)
		_facing_hand.clear()
		_facing_blade_left.clear()
		for facing in [Vector2.RIGHT, Vector2.LEFT]:
			var label := "hero_%s_%s" % [weapon_id, "right" if facing == Vector2.RIGHT else "left"]
			_player.facing_direction = facing
			_player.angel_attack_combo_index = 0
			_player.is_attacking = false
			_player.is_angel_basic_attacking = false
			_player.perform_attack()
			var tween: Tween = _player.attack_animation
			if tween == null or not _attack_visual.visible:
				_fail("Serangan hero dengan senjata tidak memicu efek senjata (%s)" % label)
				return
			if _effect.texture == null or not _effect.texture.resource_path.ends_with(EFFECT_FILES[weapon_id]):
				_fail("Efek elemental yang tampil bukan efek senjata terpasang (%s)" % label)
				return
			if _hero_effect.visible:
				_fail("MEMAKAI SENJATA: efek serangan asli karakter masih tampil (%s)" % label)
				return
			if not _weapon_sprite.visible or _weapon_sprite.texture != weapon["icon"]:
				_fail("Sprite senjata terpasang tidak digambar di tangan (%s)" % label)
				return
			if _attack_visual.scale != Vector2.ONE or absf(_attack_visual.rotation) > 0.001:
				_fail("AttackVisual dipakai untuk mirror arah, bukan pose senjata (%s)" % label)
				return
			await _check_attachment_geometry(label, facing)
			await _check_swing(label)
			if _gui:
				await _capture(label, facing, 0.04)
			await tween.finished
			if not _attack_visual.visible or _effect.visible or not _weapon_sprite.visible or _player.is_attacking:
				_fail("Efek senjata tidak berakhir bersama pose serangan atau senjata terlepas (%s)" % label)
				return
			await _check_idle_attachment(label, facing)
	print("RULE_ARMED_OK semua senjata elemental digambar di tangan hero dan efek bawaan hero tersembunyi")

# --- Bagian 3: bukti langsung bahwa efek bawaan karakter disembunyikan hanya saat senjata dipakai.
func _check_hero_overlay_rule() -> void:
	_player.equipped_weapon = ""
	var frames: SpriteFrames = _player.active_hero_animations
	var effect_texture: Texture2D = frames.get_frame_texture(&"attack_1", 0)
	if effect_texture == null:
		_fail("Frame attack_1 hero tidak tersedia untuk uji overlay")
		return
	# Data proyek saat ini belum punya animasi efek bawaan; tambahkan hanya di memori proses uji ini.
	if not frames.has_animation(&"attack_effects"):
		frames.add_animation(&"attack_effects")
	if frames.get_frame_count(&"attack_effects") == 0:
		frames.add_frame(&"attack_effects", effect_texture)

	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	_player.angel_attack_combo_index = 0
	_player.facing_direction = Vector2.RIGHT
	_player.perform_attack()
	if _player.attack_animation == null:
		_fail("Serangan hero tanpa senjata tidak memicu animasi (uji overlay)")
		return
	var unarmed_overlay: bool = _hero_effect.visible
	if not unarmed_overlay:
		_fail("TANPA SENJATA: efek serangan asli karakter (overlay HeroEffect) tidak tampil")
		return
	if _effect.visible:
		_fail("TANPA SENJATA: efek bulat generik tampil di atas overlay serangan asli")
		return
	await _player.attack_animation.finished

	_equip("weapon_flame")
	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	_player.angel_attack_combo_index = 0
	_player.facing_direction = Vector2.RIGHT
	_player.perform_attack()
	if _player.attack_animation == null:
		_fail("Serangan hero dengan senjata tidak memicu animasi (uji overlay)")
		return
	var armed_overlay: bool = _hero_effect.visible
	if armed_overlay:
		_fail("MEMAKAI SENJATA: efek serangan asli karakter (overlay HeroEffect) masih tampil")
		return
	if not _effect.texture.resource_path.ends_with(EFFECT_FILES["weapon_flame"]):
		_fail("MEMAKAI SENJATA: efek yang tampil bukan efek senjata")
		return
	await _player.attack_animation.finished
	print("RULE_HERO_OVERLAY_OK overlay_bawaan_tanpa_senjata=%s overlay_bawaan_dengan_senjata=%s" % [unarmed_overlay, armed_overlay])

# --- Bagian 4: jalur animasi skin Knight (art kanan/kiri asli) tetap sinkron.
func _check_skin_rule() -> void:
	_player.active_hero_animations = null
	_player.active_playable_hero_id = ""
	_player.active_skin_id = ""
	_player.active_skin_views = load("res://assets/Player/knight_directions.tres") as SpriteFrames
	_player.skin_attack_combo_index = -1
	if not _player._uses_flying_skin():
		_fail("Jalur serangan skin Knight tidak terpilih")
		return

	# TANPA SENJATA pada jalur skin: efek asli karakter tampil, tidak ada senjata digambar.
	_player.equipped_weapon = ""
	_player.is_attacking = false
	_player.facing_direction = Vector2.RIGHT
	_player.perform_attack()
	if _player.attack_animation == null or not _attack_visual.visible:
		_fail("Serangan skin tanpa senjata tidak memicu efek asli")
		return
	if _weapon_sprite.visible:
		_fail("TANPA SENJATA (skin): sprite senjata masih digambar")
		return
	if _effect.visible:
		_fail("TANPA SENJATA (skin): efek bulat generik masih tampil")
		return
	if _player.skin_attack_pose == &"":
		_fail("TANPA SENJATA (skin): pose serangan asli skin tidak aktif")
		return
	if _gui:
		await get_tree().create_timer(0.05).timeout
		await _capture("skin_unarmed", Vector2.RIGHT, 0.0)
	await _player.attack_animation.finished
	print("RULE_UNARMED_SKIN_OK efek_bulat=%s weapon_visible=%s" % [_effect.visible, _weapon_sprite.visible])

	for weapon_id in EFFECT_FILES:
		var weapon := _equip(weapon_id)
		_facing_hand.clear()
		_facing_blade_left.clear()
		for facing in [Vector2.RIGHT, Vector2.LEFT]:
			var label := "skin_%s_%s" % [weapon_id, "right" if facing == Vector2.RIGHT else "left"]
			_player.facing_direction = facing
			_player.is_attacking = false
			_player.perform_attack()
			var tween: Tween = _player.attack_animation
			if tween == null or not _attack_visual.visible or not _effect.visible:
				_fail("Serangan skin tidak memicu efek senjata terpasang (%s)" % label)
				return
			if _effect.texture == null or not _effect.texture.resource_path.ends_with(EFFECT_FILES[weapon_id]):
				_fail("Serangan skin memakai efek yang bukan senjata terpasang (%s)" % label)
				return
			if not _weapon_sprite.visible or _weapon_sprite.texture != weapon["icon"]:
				_fail("Senjata terpasang tidak digambar di tangan skin (%s)" % label)
				return
			if _player.skin_attack_pose != &"":
				_fail("Pose dengan tebasan bawaan masih dipakai (%s)" % label)
				return
			if absf(wrapf(_effect.rotation - facing.angle(), -PI, PI)) > 0.01:
				_fail("Rotasi efek tebasan tidak mengikuti arah hadap (%s)" % label)
				return
			if _effect.flip_v != (facing.x < -0.1):
				_fail("Flip vertikal efek tebasan tidak sesuai arah hadap (%s)" % label)
				return
			await _check_attachment_geometry(label, facing)
			await _check_swing(label)
			if _gui:
				await _capture(label, facing, 0.0)
			await tween.finished
			if not _attack_visual.visible or _effect.visible or not _weapon_sprite.visible or _player.is_attacking or _player.skin_attack_pose != &"":
				_fail("Efek skin tidak berakhir bersama pose, atau senjata terlepas (%s)" % label)
				return
			await _check_idle_attachment(label, facing)

func _equip(weapon_id: String) -> Dictionary:
	var weapon: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id].duplicate(true)
	weapon["shop_id"] = weapon_id
	weapon["icon"] = load(String(weapon["icon"]))
	weapon["attack_motion"] = LOOT_TABLE.AttackMotion.SLASH
	_player.inventory[String(weapon["name"])] = weapon
	_player.equipped_weapon = String(weapon["name"])
	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	return weapon

func _check_catalog_loadout() -> void:
	var save_manager := get_node("/root/SaveManager")
	save_manager.save_path_override = "user://weapon_attack_effect_smoke_%s.json" % OS.get_process_id()
	save_manager.load_progress()
	save_manager.complete_level_for_scene("res://scenes/level_boss_05.tscn")
	save_manager.award_coins(3000)
	_player._apply_saved_shop_items(save_manager)

	for weapon_id in SHOP_ITEM_DATABASE.WEAPON_ITEMS:
		var price := int(SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id]["price"])
		if not save_manager.owned_shop_weapon_ids.has(weapon_id) and not save_manager.buy_shop_weapon(weapon_id, price):
			_fail("Pembelian senjata gagal (%s)" % weapon_id)
			return
	for loot in LOOT_TABLE.EQUIPMENT:
		var weapon_id := String(loot["id"])
		var reward := LOOT_TABLE._make_runtime_item(weapon_id, LOOT_TABLE.ItemKind.EQUIPMENT)
		_player.collect_loot([reward])
		if save_manager.get_loot_item_count(weapon_id) != 1:
			_fail("Senjata loot tidak tercatat (%s)" % weapon_id)
			return

	var expected := EFFECT_FILES.merged(LOOT_EFFECT_FILES)
	if SHOP_ITEM_DATABASE.WEAPON_ITEMS.size() + LOOT_TABLE.EQUIPMENT.size() != expected.size():
		_fail("Daftar efek uji tidak mencakup semua senjata")
		return
	for weapon_id in expected:
		if not save_manager.equip_shop_weapon(weapon_id):
			_fail("Gagal memasang senjata (%s)" % weapon_id)
			return
		for facing in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			_player.facing_direction = facing
			_player.perform_attack()
			var tween := _player.attack_animation
			if tween == null or not _effect.visible or _effect.texture == null or _effect.texture.resource_path.get_file() != expected[weapon_id]:
				_fail("Efek senjata terpasang salah (%s, %s)" % [weapon_id, facing])
				return
			if absf(wrapf(_effect.rotation - facing.angle(), -PI, PI)) > 0.01:
				_fail("Efek senjata tidak mengikuti arah serangan (%s, %s)" % [weapon_id, facing])
				return
			var initial_position := _effect.position
			await get_tree().create_timer(0.06).timeout
			if weapon_id == "loot_and_spear" and (_effect.position - initial_position).dot(facing) <= 0.0:
				_fail("Efek Tombak AND tidak melaju ke arah tusukan (%s)" % facing)
				return
			if weapon_id == "loot_xor_staff" and absf(wrapf(_effect.rotation - facing.angle(), -PI, PI)) <= 0.01:
				_fail("Pusaran Tongkat XOR tidak berputar (%s)" % facing)
				return
			await tween.finished
			if _effect.visible or not _weapon_sprite.visible:
				_fail("Visual senjata tidak kembali ke pose diam (%s, %s)" % [weapon_id, facing])
				return

	save_manager.load_progress()
	_player._apply_saved_shop_items(save_manager)
	_player.perform_attack()
	var saved_attack := _player.attack_animation
	var saved_weapon_id: String = save_manager.get_active_weapon_id()
	if saved_attack == null or _effect.texture.resource_path.get_file() != LOOT_EFFECT_FILES.get(saved_weapon_id, ""):
		_fail("Efek senjata loot tidak pulih dari save")
		return
	if not save_manager.equip_shop_weapon("weapon_thunder") or _effect.visible or _player.is_attacking:
		_fail("Efek senjata sebelumnya masih aktif setelah mengganti senjata")
		return
	_player.perform_attack()
	if _player.attack_animation == null or _effect.texture.resource_path.get_file() != EFFECT_FILES["weapon_thunder"]:
		_fail("Serangan setelah pergantian masih menampilkan efek lama")
		return
	await _player.attack_animation.finished
	_check_equipped_skins(save_manager, expected)
	DirAccess.remove_absolute(save_manager.save_path_override)
	print("RULE_CATALOG_OK 5 senjata toko dan 4 senjata loot pada 4 arah, pemulihan save, dan pergantian saat menyerang")

func _check_equipped_skins(save_manager: Node, effects: Dictionary) -> void:
	_player.set_physics_process(false)
	var skin_ids := SHOP_ITEM_DATABASE.CHARACTER_ITEMS.keys()
	skin_ids.append(PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID)
	for skin_id in skin_ids:
		var hero := PLAYABLE_HERO_DATABASE.has_hero(skin_id)
		if not hero and not save_manager.owned_shop_skin_ids.has(skin_id):
			save_manager.owned_shop_skin_ids.append(skin_id)
		var selected: bool = save_manager.select_playable_hero(skin_id) if hero else save_manager.equip_shop_skin(skin_id)
		if not selected:
			_fail("Gagal memasang skin (%s)" % skin_id)
			return
		var atlas_path := "res://assets/Player/equipped/%s.png" % String(skin_id).trim_prefix("skin_")
		for weapon_id in effects:
			if not save_manager.equip_shop_weapon(weapon_id):
				_fail("Gagal memasang senjata (%s, %s)" % [skin_id, weapon_id])
				return
			for direction in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
				_player.facing_direction = direction
				for pose in [&"idle", &"walk", &"fly"]:
					_player.velocity = Vector2.ZERO if pose == &"idle" else direction * 100.0
					_player.skin_move_elapsed = 0.3 if pose == &"fly" else 0.0
					_player.dragon_move_steps = 1 if pose == &"fly" else 0
					_player._update_sprite(0.02)
					_player._update_equipped_weapon_visual()
					if not _has_single_equipped_weapon(atlas_path, weapon_id):
						_fail("Sprite bersenjata atau titik pegangan salah (%s, %s, %s, %s)" % [skin_id, weapon_id, direction, pose])
						return
				_player.perform_attack()
				if not _has_single_equipped_weapon(atlas_path, weapon_id) or _effect.texture.resource_path.get_file() != effects[weapon_id]:
					_fail("Serangan beralih ke sprite senjata bawaan (%s, %s, %s)" % [skin_id, weapon_id, direction])
					return
				_player.attack_animation.kill()
				_player._finish_attack()
		if not save_manager.equip_shop_weapon("") or _weapon_sprite.visible or not _player.equipped_body_frame.is_empty():
			_fail("Sprite skin asli tidak dipulihkan saat melepas senjata (%s)" % skin_id)
			return

	_player.set_physics_process(true)
	print("RULE_SKIN_LOADOUT_OK 5 skin dan Angel of Hanhan x 9 senjata x 4 arah; pemulihan sprite asli")

func _has_single_equipped_weapon(atlas_path: String, weapon_id: String) -> bool:
	var body := _player.sprite.texture as AtlasTexture
	var skin := atlas_path.get_file().get_basename()
	var clean_original := "res://assets/Player/%s/processed/tampilan_belakang_01.png" % skin
	var uses_clean_back := skin != "mage_knight" and _player.sprite.texture.resource_path == clean_original
	var expected_icon: String = SHOP_ITEM_DATABASE.get_weapon(weapon_id)["icon"]
	var hand: Vector2 = _player.get_weapon_pose()["hand"]
	return (
		(uses_clean_back or (body != null and body.atlas.resource_path == atlas_path))
		and _weapon_sprite.visible and _weapon_sprite.texture.resource_path == expected_icon
		and hand.is_equal_approx(_attack_visual.position)
	)

# --- Geometri: senjata menempel di titik pegangan frame animasi, arah sinkron, tercermin kanan/kiri.
func _check_attachment_geometry(label: String, facing: Vector2) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Dictionary = _player.get_weapon_pose()
	var hand: Vector2 = pose["hand"]
	var sync_delta: float = hand.distance_to(_attack_visual.position)
	print("WEAPON_SYNC %s delta=%.2fpx hand=%s" % [label, sync_delta, hand])
	if sync_delta > 12.0:
		_fail("AttackVisual tidak mengikuti titik pegangan frame animasi (%s, delta=%.2f px)" % [label, sync_delta])
		return
	_attack_visual.set_weapon_pose(pose)
	if hand.distance_to(_attack_visual.position) > 0.01:
		_fail("AttackVisual tidak menempel di titik pegangan setelah sinkronisasi (%s)" % label)
		return
	var box: Rect2 = _player._get_sprite_visible_box()
	if not box.has_point(hand):
		_fail("Pegangan senjata jatuh di luar badan karakter (%s)" % label)
		return
	var blade_left: bool = cos(deg_to_rad(float(pose["angle"]))) < 0.0
	var art_left: bool = _player.sprite.flip_h or _player._weapon_art_faces_left()
	if art_left == (facing == Vector2.LEFT):
		if blade_left != (facing == Vector2.LEFT):
			_fail("Arah bilah tidak sinkron dengan arah hadap karakter (%s)" % label)
			return
	else:
		print("NOTE artwork tidak di-mirror untuk hadap %s pada %s; pose senjata mengikuti artwork" % [facing, label])
	var offset: float = hand.x - box.get_center().x
	var key := "right" if facing == Vector2.RIGHT else "left"
	if key == "right":
		_facing_hand["right"] = offset
		_facing_blade_left["right"] = blade_left
	elif _facing_hand.has("right"):
		var right_offset: float = _facing_hand["right"]
		if signf(right_offset) == signf(offset):
			_fail("Posisi pegangan tidak tercermin antara hadap kanan dan kiri (%s)" % label)
			return
		if _facing_blade_left["right"] == blade_left:
			_fail("Arah bilah tidak tercermin antara hadap kanan dan kiri (%s)" % label)
			return
		print("WEAPON_MIRROR %s offset_right=%.2f offset_left=%.2f" % [label, right_offset, offset])
	print("WEAPON_GEOMETRY %s hand=%s box=%s blade_px=%.1f angle=%.1f blade_left=%s" % [label, hand, box, _attack_visual.weapon_blade_px, float(pose["angle"]), blade_left])

# --- Ayunan: bilah harus bergerak selama durasi serangan.
func _check_swing(label: String) -> void:
	var start_angle: float = _attack_visual.current_swing_angle()
	var best := 0.0
	var later_angle := start_angle
	for step in range(5):
		await get_tree().create_timer(0.03).timeout
		later_angle = _attack_visual.current_swing_angle()
		best = maxf(best, absf(later_angle - start_angle))
	if best < 25.0:
		_fail("Bilah senjata tidak bergerak mengikuti ayunan serangan (%s, delta=%.1f)" % [label, best])
		return
	print("WEAPON_SWING %s start=%.1f akhir=%.1f delta_maks=%.1f" % [label, start_angle, later_angle, best])

# --- Setelah serangan: senjata tetap di tangan (bukan mengambang) dan efek senjata tidak tampil.
func _check_idle_attachment(label: String, facing: Vector2) -> void:
	_player._update_equipped_weapon_visual()
	# Tunggu beberapa tick fisika: pose senjata disinkronkan di _physics_process, bukan di render frame.
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().create_timer(0.05).timeout
	if not _attack_visual.visible or not _weapon_sprite.visible or _effect.visible:
		_fail("Kondisi diam: senjata tidak tampil di tangan atau efek masih terlihat (%s)" % label)
		return
	var pose: Dictionary = _player.get_weapon_pose()
	var box: Rect2 = _player._get_sprite_visible_box()
	if not box.has_point(pose["hand"]):
		_fail("Kondisi diam: pegangan senjata keluar dari badan karakter (%s)" % label)
		return
	var idle_delta: float = pose["hand"].distance_to(_attack_visual.position)
	print("WEAPON_IDLE_SYNC %s delta=%.2fpx hand=%s" % [label, idle_delta, pose["hand"]])
	if idle_delta > 3.0:
		_fail("Kondisi diam: senjata mengambang, tidak menempel pada tangan (%s, delta=%.2f px)" % [label, idle_delta])
		return
	_attack_visual.set_weapon_pose(pose)
	if _gui:
		await _check_attachment_pixels(label + "_idle", facing)

# --- Bukti piksel: titik pegangan ada di badan karakter, dan bilah baru menonjol melewati bilah lama.
func _check_attachment_pixels(label: String, facing: Vector2) -> void:
	if not await _ensure_screen_map():
		print("NOTE pemeriksaan piksel dilewati, kalibrasi layar tidak tersedia (%s)" % label)
		return
	var region := Rect2(_roi.position, _roi.size)
	if region.size.x < 6.0 or region.size.y < 6.0:
		return
	var region_i := _roi
	_attack_visual.visible = false
	await RenderingServer.frame_post_draw
	var plain := await _grab_frame()
	_attack_visual.visible = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var armed := await _grab_frame()
	if plain == null or armed == null:
		return
	if _debug_save:
		plain.save_png(ProjectSettings.globalize_path("res://tests/runtime_attack_%s_plain.png" % label))
		armed.save_png(ProjectSettings.globalize_path("res://tests/runtime_attack_%s_armed.png" % label))
	var background := plain.get_pixel(2, 2)
	if not _debug_dumped:
		_debug_dumped = true
		var full_rect := Rect2i(Vector2i.ZERO, plain.get_size())
		print("VIEW_DEBUG player_global=%s sprite_global=%s sprite_scale=%s visible_rect=%s tex_size=%s canvas=%s extent=%s" % [_player.global_position, _player.sprite.global_position, _player.sprite.scale, get_viewport().get_visible_rect(), get_viewport().get_texture().get_size(), get_viewport().get_canvas_transform(), _content_extent(plain, background, full_rect)])
	var hand_screen := _canvas_to_screen(_player.get_weapon_pose()["hand"])
	var hand_point := Vector2i(int(roundf(hand_screen.x)), int(roundf(hand_screen.y)))
	var nearby := 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if _is_character_pixel(plain, Vector2i(hand_point.x + dx, hand_point.y + dy), background):
				nearby += 1
	print("WEAPON_PIXEL_DEBUG %s hand_screen=%s nearby=%d region=%s" % [label, hand_screen, nearby, region])
	if nearby < 4:
		print("NOTE titik pegangan berada di tepi siluet karakter (%s, piksel sekitar=%d)" % [label, nearby])
	var plain_extent := _content_extent(plain, background, region_i)
	var armed_extent := _content_extent(armed, background, region_i)
	var blade_left: bool = cos(deg_to_rad(_attack_visual.current_swing_angle())) < 0.0
	var new_pixels := 0
	var sum := Vector2.ZERO
	for y in range(region_i.position.y, region_i.end.y):
		for x in range(region_i.position.x, region_i.end.x):
			if _is_character_pixel(armed, Vector2i(x, y), background) and not _is_character_pixel(plain, Vector2i(x, y), background):
				new_pixels += 1
				sum += Vector2(x, y)
	if new_pixels < 12:
		_fail("Senjata tidak terlihat menempel pada karakter di frame diam (%s, pixel baru=%d)" % [label, new_pixels])
		return
	var centroid := sum / float(new_pixels)
	var hand_distance := centroid.distance_to(hand_screen)
	var tolerance: float = float(_attack_visual.weapon_blade_px) * _screen_scale.x * 0.9 + 20.0
	print("WEAPON_CENTROID %s new_pixels=%d centroid=%s hand=%s jarak=%.1fpx batas=%.1fpx" % [label, new_pixels, centroid, hand_screen, hand_distance, tolerance])
	if hand_distance > tolerance:
		_fail("Bilah senjata tidak berada di sekitar tangan (%s, jarak=%.1f px)" % [label, hand_distance])
		return
	if blade_left and armed_extent.position.x >= plain_extent.position.x:
		_fail("Bilah senjata tidak menonjol melewati bilah lama ke arah kiri (%s)" % label)
		return
	if not blade_left and armed_extent.end.x <= plain_extent.end.x:
		_fail("Bilah senjata tidak menonjol melewati bilah lama ke arah kanan (%s)" % label)
		return
	print("WEAPON_PIXELS %s new_pixels=%d plain_extent=%s armed_extent=%s" % [label, new_pixels, plain_extent, armed_extent])

func _is_character_pixel(image: Image, point: Vector2i, background: Color) -> bool:
	if point.x < 0 or point.y < 0 or point.x >= image.get_width() or point.y >= image.get_height():
		return false
	var pixel := image.get_pixel(point.x, point.y)
	if background.a < 0.5:
		return pixel.a > 0.5
	return absf(pixel.r - background.r) + absf(pixel.g - background.g) + absf(pixel.b - background.b) > 0.12

func _content_extent(image: Image, background: Color, region: Rect2i) -> Rect2i:
	var min_x := 1 << 30
	var min_y := 1 << 30
	var max_x := -1
	var max_y := -1
	for y in range(maxi(region.position.y, 0), mini(region.end.y, image.get_height())):
		for x in range(maxi(region.position.x, 0), mini(region.end.x, image.get_width())):
			if _is_character_pixel(image, Vector2i(x, y), background):
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return Rect2i(Vector2i.ZERO, Vector2i.ZERO)
	return Rect2i(Vector2i(min_x, min_y), Vector2i(max_x - min_x + 1, max_y - min_y + 1))

# Kalibrasi pemetaan dunia -> piksel gambar layar dari bbox karakter (tahan terhadap skala HiDPI/stretch).
func _ensure_screen_map() -> bool:
	if _screen_map_ready:
		return true
	if _screen_map_failed:
		return false
	_screen_map_attempts += 1
	if _screen_map_attempts > 2:
		_screen_map_failed = true
		print("SCREEN_MAP_DISABLED terlalu banyak percobaan kalibrasi gagal")
		return false
	_attack_visual.visible = false
	await RenderingServer.frame_post_draw
	var image := await _grab_frame()
	_attack_visual.visible = true
	if image == null:
		return false
	var box: Rect2 = _player._get_sprite_visible_box()
	var background := image.get_pixel(2, 2)
	var bbox: Rect2i = _content_extent(image, background, Rect2i(Vector2i.ZERO, image.get_size()))
	if bbox.size.x < 4 or bbox.size.y < 4 or box.size.x < 1.0 or box.size.y < 1.0:
		print("SCREEN_MAP_UNAVAILABLE bbox=%s world_box=%s image=%s" % [bbox, box, image.get_size()])
		return false
	var scale := Vector2(float(bbox.size.x) / box.size.x, float(bbox.size.y) / box.size.y)
	var offset := Vector2(bbox.position) - box.position * scale
	var center_screen: Vector2 = (box.position + box.size * 0.5) * scale + offset
	var center_point := Vector2i(int(roundf(center_screen.x)), int(roundf(center_screen.y)))
	if not _is_character_pixel(image, center_point, background):
		print("SCREEN_MAP_UNRELIABLE bbox=%s world_box=%s image=%s center=%s" % [bbox, box, image.get_size(), center_point])
		return false
	_screen_map_failed = false
	_screen_scale = scale
	_screen_offset = offset
	_roi = Rect2i(bbox.position, bbox.size).grow(60)
	_screen_map_ready = true
	print("SCREEN_MAP scale=%s offset=%s image=%s bbox=%s world_box=%s roi=%s" % [_screen_scale, _screen_offset, image.get_size(), bbox, box, _roi])
	return true

func _canvas_to_screen(world_point: Vector2) -> Vector2:
	if not _screen_map_ready:
		return get_viewport().get_canvas_transform() * world_point
	return world_point * _screen_scale + _screen_offset

func _grab_frame() -> Image:
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print("RUNTIME_SCREENSHOT_UNAVAILABLE: no viewport texture")
		return null
	var image := viewport_texture.get_image()
	if image == null or image.is_empty():
		print("RUNTIME_SCREENSHOT_UNAVAILABLE: empty viewport image")
		return null
	return image

func _capture(label: String, facing: Vector2, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var map_ready: bool = await _ensure_screen_map()
	var image := await _grab_frame()
	if image == null:
		return
	var path := "res://tests/runtime_attack_%s.png" % label
	if image.save_png(ProjectSettings.globalize_path(path)) == OK:
		print("RUNTIME_SCREENSHOT=%s" % path)
	if not map_ready:
		return
	var box: Rect2 = _player._get_sprite_visible_box()
	var top_left := _canvas_to_screen(box.position)
	var bottom_right := _canvas_to_screen(box.position + box.size)
	var screen_rect := Rect2(top_left, bottom_right - top_left).abs().grow(16.0)
	var crop_rect := Rect2i(screen_rect.position.floor(), screen_rect.size.ceil()).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if crop_rect.size.x < 6 or crop_rect.size.y < 6:
		return
	var crop := image.get_region(crop_rect)
	crop.resize(crop.get_width() * 4, crop.get_height() * 4, Image.INTERPOLATE_NEAREST)
	var zoom_path := "res://tests/runtime_attack_%s_zoom.png" % label
	if crop.save_png(ProjectSettings.globalize_path(zoom_path)) == OK:
		print("RUNTIME_SCREENSHOT=%s" % zoom_path)

func _fail(message: String) -> void:
	_failed = true
	push_error(message)
	print("FAIL: %s" % message)
	get_tree().quit(1)
