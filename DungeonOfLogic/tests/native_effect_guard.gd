extends Node

# Uji fokus bug: "efek serangan asli karakter masih terlihat saat memakai senjata".
# Aturan chiko: memakai senjata -> art/efek serangan bawaan karakter TIDAK tampil;
# tanpa senjata -> art/efek serangan bawaan tampil seperti biasa.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const THUNDER_EFFECT_FILE := "thunder_sword_efek.png"
const SKIN_VIEW_FILES := {
	"skin_knight": "res://assets/Player/knight_directions.tres",
	"skin_paladin": "res://assets/Player/paladin_directions.tres",
	"skin_mage_knight": "res://assets/Player/mage_knight_directions.tres",
	"skin_angel_knight": "res://assets/Player/angel_knight_directions.tres"
}

var _player: Player
var _attack_visual: Node2D
var _effect: Sprite2D
var _hero_effect: Sprite2D
var _weapon_sprite: Sprite2D
var _fails: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_player = PLAYER_SCENE.instantiate()
	get_tree().root.add_child(_player)
	await get_tree().process_frame
	_attack_visual = _player.get_node("AttackVisual")
	_effect = _attack_visual.get_node("Effect")
	_hero_effect = _player.get_node("HeroEffect")
	_weapon_sprite = _attack_visual.get_node("Grip/Weapon")
	await _check_skin_paths()
	await _check_dark_knight_hero()
	await _check_angel_hero()
	await _check_impact_flash()
	_player.queue_free()
	if _fails.is_empty():
		print("GUARD_PASS art/efek serangan bawaan tersembunyi saat memakai senjata dan tetap tampil tanpa senjata")
		get_tree().quit(0)
		return
	for failure in _fails:
		print("GUARD_FAIL %s" % failure)
	get_tree().quit(1)

func _arm(weapon_id: String) -> Dictionary:
	var weapon: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id].duplicate(true)
	weapon["shop_id"] = weapon_id
	weapon["icon"] = load(String(weapon["icon"]))
	weapon["attack_motion"] = LOOT_TABLE.AttackMotion.SLASH
	_player.inventory[String(weapon["name"])] = weapon
	_player.equipped_weapon = String(weapon["name"])
	_slot_ready()
	return weapon

func _disarm() -> void:
	_player.equipped_weapon = ""
	_slot_ready()

func _slot_ready() -> void:
	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	_player.angel_attack_combo_index = 0

func _use_skin(skin_id: String) -> void:
	_player.active_hero_animations = null
	_player.active_playable_hero_id = ""
	_player.active_skin_id = skin_id
	_player.active_skin_views = load(SKIN_VIEW_FILES[skin_id]) as SpriteFrames
	_player.skin_attack_combo_index = -1

func _wait_attack_end() -> void:
	if _player.attack_animation != null:
		await _player.attack_animation.finished
	_slot_ready()

# --- 1. Jalur skin (Knight, Paladin, Mage Knight, Angel Knight) arah kanan dan kiri.
func _check_skin_paths() -> void:
	for skin_id in SKIN_VIEW_FILES:
		_use_skin(skin_id)
		for facing in [Vector2.RIGHT, Vector2.LEFT]:
			var direction_name := "right" if facing == Vector2.RIGHT else "left"
			var pose := StringName("attack_%s" % direction_name)
			var label := "%s_%s" % [skin_id, direction_name]
			var views: SpriteFrames = _player.active_skin_views
			var has_pose: bool = views != null and views.has_animation(pose)

			_disarm()
			_player.facing_direction = facing
			_player.perform_attack()
			if has_pose and _player.skin_attack_pose != pose:
				_fails.append("TANPA SENJATA %s: art pose serang bawaan tidak dipakai" % label)
			await _wait_attack_end()

			_arm("weapon_thunder")
			_player.facing_direction = facing
			_player.perform_attack()
			if _player.skin_attack_pose != &"":
				_fails.append("MEMAKAI SENJATA %s: art pose serang bawaan (%s) masih dipakai" % [label, _player.skin_attack_pose])
			if _effect.texture == null or not String(_effect.texture.resource_path).ends_with(THUNDER_EFFECT_FILE):
				_fails.append("MEMAKAI SENJATA %s: efek senjata tidak tampil" % label)
			await _wait_attack_end()
			if _player.skin_attack_pose != &"":
				_fails.append("MEMAKAI SENJATA %s: pose serang bawaan tidak dilepas setelah serangan" % label)
	print("GUARD_SKIN_OK 4 skin x kanan/kiri: art bawaan dipakai tanpa senjata, tidak dipakai saat memakai senjata")

# --- 2. Jalur playable hero dragon knight (art pose serangnya memuat tebasan gelap).
func _check_dark_knight_hero() -> void:
	_player.active_skin_views = null
	_player.active_skin_id = PLAYABLE_HERO_DATABASE.DARK_KNIGHT_SKIN_ID
	_player.active_playable_hero_id = ""
	_player.active_hero_animations = PLAYABLE_HERO_DATABASE.get_dark_knight_animation_frames()
	if _player.active_hero_animations == null:
		_fails.append("Animasi dragon knight tidak bisa dimuat")
		return
	if not _player._is_dragon_knight():
		_fails.append("Jalur dragon knight tidak terpilih")
		return
	for facing in [Vector2.RIGHT, Vector2.LEFT]:
		var direction_name := "right" if facing == Vector2.RIGHT else "left"
		var expected := StringName("attack_left_1" if facing == Vector2.LEFT else "attack_1")

		_disarm()
		_player.facing_direction = facing
		_player.hero_animation_name = &"idle_side"
		_player.perform_attack()
		if _player.hero_animation_name != expected:
			_fails.append("TANPA SENJATA dragon knight %s: art pose serang bawaan tidak dipakai (%s)" % [direction_name, _player.hero_animation_name])
		await _wait_attack_end()

		_arm("weapon_thunder")
		_player.facing_direction = facing
		_player.hero_animation_name = &"idle_side"
		_player.perform_attack()
		if String(_player.hero_animation_name).begins_with("attack"):
			_fails.append("MEMAKAI SENJATA dragon knight %s: art pose serang bawaan (%s) masih dipakai" % [direction_name, _player.hero_animation_name])
		if _hero_effect.visible:
			_fails.append("MEMAKAI SENJATA dragon knight %s: overlay efek bawaan masih tampil" % direction_name)
		await _wait_attack_end()
	print("GUARD_DARK_KNIGHT_OK art bawaan dipakai tanpa senjata, tidak dipakai saat memakai senjata")

# --- 3. Jalur playable hero angel (art pose serangnya bersih, tidak boleh ikut hilang).
func _check_angel_hero() -> void:
	_player.active_skin_views = null
	_player.active_skin_id = ""
	_player.active_playable_hero_id = PLAYABLE_HERO_DATABASE.ANGEL_OF_HANHAN_ID
	_player.active_hero_animations = PLAYABLE_HERO_DATABASE.get_angel_animation_frames()
	if _player.active_hero_animations == null:
		_fails.append("Animasi angel of hanhan tidak bisa dimuat")
		return

	_disarm()
	_player.facing_direction = Vector2.RIGHT
	_player.perform_attack()
	if not _attack_visual.visible or _effect.visible or _weapon_sprite.visible or _player.hero_animation_name != &"attack_1":
		_fails.append("TANPA SENJATA angel: pose/efek serangan asli tidak tampil bersih (%s)" % _player.hero_animation_name)
	await _wait_attack_end()

	_arm("weapon_thunder")
	_player.facing_direction = Vector2.RIGHT
	_player.hero_animation_name = &"idle"
	_player.perform_attack()
	if _hero_effect.visible:
		_fails.append("MEMAKAI SENJATA angel: overlay efek bawaan masih tampil")
	if _effect.texture == _attack_visual.unarmed_effect:
		_fails.append("MEMAKAI SENJATA angel: efek bawaan karakter masih tampil")
	if _player.hero_animation_name != &"attack_1":
		_fails.append("Angel: pose serang bawaan hilang padahal art-nya tanpa tebasan (%s)" % _player.hero_animation_name)
	await _wait_attack_end()
	print("GUARD_ANGEL_OK efek asli tampil tanpa senjata, efek senjata tampil saat memakai senjata")

# --- 4. Kedipan impact elemental tidak boleh memakai sprite efek bawaan karakter.
func _check_impact_flash() -> void:
	var weapon: Dictionary = _arm("weapon_thunder")
	_player.active_hero_animations = null
	_player.active_playable_hero_id = ""
	_player.active_skin_id = ""
	_player.active_skin_views = load(SKIN_VIEW_FILES["skin_knight"]) as SpriteFrames
	_player.facing_direction = Vector2.RIGHT
	_attack_visual.play(weapon, Vector2.RIGHT, 0.2)
	var found := _attack_visual.find_children("ElementalImpactFlash", "Sprite2D", true, false)
	if found.is_empty():
		_fails.append("Kedipan impact elemental tidak dibuat")
		return
	var flash: Sprite2D = found[0] as Sprite2D
	if flash == null:
		_fails.append("Kedipan impact elemental bukan Sprite2D")
		return
	var flash_texture: Texture2D = flash.texture
	if flash_texture == null or flash_texture == _attack_visual.unarmed_effect:
		_fails.append("MEMAKAI SENJATA: kedipan impact memakai sprite efek bawaan karakter")
		return
	if not String(flash_texture.resource_path).ends_with(THUNDER_EFFECT_FILE):
		_fails.append("Kedipan impact bukan artwork senjata (%s)" % String(flash_texture.resource_path))
		return
	print("GUARD_FLASH_OK tekstur_kedipan=%s" % String(flash_texture.resource_path))
