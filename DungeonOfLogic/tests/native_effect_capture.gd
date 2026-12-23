extends Node

# Bukti visual runtime (GUI/Vulkan): serangan TANPA senjata vs MEMAKAI senjata.
# Aturan chiko: memakai senjata -> art/efek serangan bawaan karakter tidak tampil.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const SHOP_ITEM_DATABASE := preload("res://scripts/shop_item_database.gd")
const LOOT_TABLE := preload("res://scripts/loot_table.gd")
const PLAYABLE_HERO_DATABASE := preload("res://scripts/playable_hero_database.gd")
const OUT_DIR := "res://tests/native_capture"

var _player: Player
var _attack_visual: Node2D
var _effect: Sprite2D
var _weapon_sprite: Sprite2D

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_player = PLAYER_SCENE.instantiate()
	get_tree().root.add_child(_player)
	await get_tree().process_frame
	_attack_visual = _player.get_node("AttackVisual")
	_effect = _attack_visual.get_node("Effect")
	_weapon_sprite = _attack_visual.get_node("Grip/Weapon")
	_player.position = get_viewport().get_visible_rect().size * 0.5
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Tunggu jendela benar-benar siap supaya skala stretch sama di semua tangkapan.
	await get_tree().create_timer(0.8).timeout
	print("CAPTURE_INFO canvas_scale_awal=%s visible_rect=%s viewport=%s" % [get_viewport().get_canvas_transform().get_scale(), get_viewport().get_visible_rect().size, get_viewport().get_texture().get_image().get_size()])
	# Paladin + Thunder Sword = kombinasi pada save chiko.
	await _shot_pair("paladin", "skin_paladin", "res://assets/Player/paladin_directions.tres")
	await _shot_pair("knight", "skin_knight", "res://assets/Player/knight_directions.tres")
	await _shot_pair("dark_knight", PLAYABLE_HERO_DATABASE.DARK_KNIGHT_SKIN_ID, "")
	_player.queue_free()
	get_tree().quit(0)

func _shot_pair(tag: String, skin_id: String, views_path: String) -> void:
	_player.active_playable_hero_id = ""
	_player.active_skin_id = skin_id
	if views_path == "":
		_player.active_skin_views = null
		_player.active_hero_animations = PLAYABLE_HERO_DATABASE.get_dark_knight_animation_frames()
	else:
		_player.active_skin_views = load(views_path) as SpriteFrames
		_player.active_hero_animations = null
	await _shot("%s_tanpa_senjata" % tag, "")
	await _shot("%s_pakai_thunder" % tag, "weapon_thunder")

func _shot(label: String, weapon_id: String) -> void:
	_player.equipped_weapon = ""
	if weapon_id != "":
		var weapon: Dictionary = SHOP_ITEM_DATABASE.WEAPON_ITEMS[weapon_id].duplicate(true)
		weapon["shop_id"] = weapon_id
		weapon["icon"] = load(String(weapon["icon"]))
		weapon["attack_motion"] = LOOT_TABLE.AttackMotion.SLASH
		_player.inventory[String(weapon["name"])] = weapon
		_player.equipped_weapon = String(weapon["name"])
	_player.is_attacking = false
	_player.is_angel_basic_attacking = false
	_player.angel_attack_combo_index = 0
	_player.skin_attack_combo_index = -1
	_player.facing_direction = Vector2.RIGHT
	if _player._is_dragon_knight():
		_player.hero_animation_name = &"idle_side"
	await get_tree().physics_frame
	_player.perform_attack()
	await get_tree().create_timer(0.06).timeout
	await _grab(label + "_1")
	await get_tree().create_timer(0.06).timeout
	await _grab(label + "_2")
	await get_tree().create_timer(0.6).timeout

func _grab(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		print("CAPTURE_FAIL %s: gambar viewport tidak tersedia" % label)
		return
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, label]))
	var canvas := get_viewport().get_canvas_transform()
	var box: Rect2 = _player._get_sprite_visible_box()
	var top_left: Vector2 = canvas * box.position
	var bottom_right: Vector2 = canvas * (box.position + box.size)
	var rect := Rect2(top_left, bottom_right - top_left).abs().grow(26.0)
	var crop_rect := Rect2i(Vector2i(rect.position.floor()), Vector2i(rect.size.ceil())).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop: Image = image.get_region(crop_rect)
	crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(ProjectSettings.globalize_path("%s/%s_zoom.png" % [OUT_DIR, label]))
	print("CAPTURE %s image=%s scale=%s crop=%s efek_terlihat=%s senjata_terlihat=%s animasi=%s" % [label, image.get_size(), canvas.get_scale(), crop_rect, _effect.visible, _weapon_sprite.visible, _player.hero_animation_name])
