extends RefCounted

const ANGEL_OF_HANHAN_ID := "angel_of_hanhan"
const ANGEL_FRAME_DIRECTORY := "res://assets/Player/angel_of_hanhan"
const ANGEL_CUSTOM_FRAME_DIRECTORY := "res://assets/Player/angel of hanhan/processed"
const DARK_KNIGHT_SKIN_ID := "skin_dark_knight"
const DARK_KNIGHT_FRAME_DIRECTORY := "res://assets/Player/dark_knight/processed"
const HEROES := {
	ANGEL_OF_HANHAN_ID: {
		"name": "Angel of Hanhan",
		"description": "Ksatria cahaya bersayap dengan pedang suci dan aura emas-ungu.",
		"max_hp": 300,
		"attack_damage": 60,
		"defense": 50,
		"weapon_name": "Holy Sword",
		"portrait": ANGEL_FRAME_DIRECTORY + "/angel_of_hanhan_portrait.png",
		"required_completed_level": "level_5",
		"free": true
	}
}
const ANIMATIONS := {
	&"idle": {"row": 1, "frames": [0], "speed": 1.0, "loop": false},
	&"idle_side": {"row": 2, "frames": [0], "speed": 1.0, "loop": false},
	&"idle_up": {"row": 3, "frames": [0], "speed": 1.0, "loop": false},
	&"walk": {"row": 2, "frames": [0, 1, 2], "speed": 9.0, "loop": true},
	&"run": {"row": 2, "frames": [0, 1, 2], "speed": 13.0, "loop": true},
	&"walk_down": {"row": 1, "frames": [0, 1, 2], "speed": 9.0, "loop": true},
	&"walk_up": {"row": 3, "frames": [0, 1, 2], "speed": 9.0, "loop": true},
	&"attack_1": {"row": 0, "frames": [0], "speed": 1.0, "loop": false},
	&"attack_2": {"row": 0, "frames": [0], "speed": 1.0, "loop": false},
	&"attack_3": {"row": 0, "frames": [0], "speed": 1.0, "loop": false},
	&"holy_slash": {"row": 4, "frames": [0, 1, 2, 3, 4, 5, 6, 7, 8], "speed": 18.0, "loop": false},
	&"divine_crescent": {"row": 4, "frames": [0, 1, 2, 3, 4, 5, 6, 7, 8], "speed": 16.0, "loop": false},
	&"celestial_wings": {"row": 5, "frames": [0, 1, 2, 3, 4, 5, 6], "speed": 12.0, "loop": false},
	&"heaven_judgment": {"row": 5, "frames": [0, 1, 2, 3, 4, 5, 6], "speed": 14.0, "loop": false},
	&"hit": {"row": 1, "frames": [0], "speed": 1.0, "loop": false},
	&"death": {"row": 5, "frames": [8], "speed": 1.0, "loop": false},
	&"victory": {"row": 1, "frames": [0, 1, 2, 3, 4, 5, 6, 7, 8], "speed": 6.0, "loop": true},
	&"holy_effects": {"row": 6, "frames": [0, 1, 2, 3, 4, 5, 6, 7, 8], "speed": 12.0, "loop": false}
}
const CUSTOM_ANIMATION_FILES := {
	&"idle": ["down_01.png"],
	&"idle_side": ["side_01.png"],
	&"idle_up": ["up_01.png"],
	&"walk": ["side_01.png", "side_02.png", "side_03.png"],
	&"run": ["side_01.png", "side_02.png", "side_03.png"],
	&"walk_down": ["down_01.png", "down_02.png", "down_03.png"],
	&"walk_up": ["up_01.png", "up_02.png", "up_03.png"],
	&"attack_1": ["attack_01.png"],
	&"attack_2": ["attack_02.png"],
	&"attack_3": ["attack_03.png"]
}
const DARK_KNIGHT_ANIMATIONS := {
	&"idle": {"files": ["tampilan_kanan_01.png"], "speed": 1.0, "loop": false},
	&"idle_side": {"files": ["tampilan_kanan_01.png"], "speed": 1.0, "loop": false},
	&"idle_left": {"files": ["tampilan_kiri_01.png"], "speed": 1.0, "loop": false},
	&"idle_up": {"files": ["tampilan_belakang_01.png"], "speed": 1.0, "loop": false},
	&"walk": {"files": ["gerakan_01.png"], "speed": 2.0, "loop": true},
	&"run": {"files": ["gerakan_01.png"], "speed": 2.0, "loop": true},
	&"walk_left": {"files": ["tampilan_kiri_01.png"], "speed": 2.0, "loop": true},
	&"walk_down": {"files": ["tampilan_kanan_01.png"], "speed": 2.0, "loop": true},
	&"walk_up": {"files": ["tampilan_belakang_01.png"], "speed": 2.0, "loop": true},
	&"fly": {"files": ["terbang_01.png"], "speed": 2.0, "loop": true},
	&"fly_up": {"files": ["terbang_01.png"], "speed": 2.0, "loop": true},
	&"fly_down": {"files": ["terbang_01.png"], "speed": 2.0, "loop": true},
	&"attack_1": {"files": ["serangan_01.png"], "speed": 1.0, "loop": false},
	&"attack_2": {"files": ["serangan_02.png"], "speed": 1.0, "loop": false},
	&"attack_3": {"files": ["serangan_03.png"], "speed": 1.0, "loop": false},
	&"attack_left_1": {"files": ["serangan_kiri_01.png"], "speed": 1.0, "loop": false},
	&"attack_left_2": {"files": ["serangan_kiri_02.png"], "speed": 1.0, "loop": false},
	&"attack_left_3": {"files": ["serangan_kiri_03.png"], "speed": 1.0, "loop": false},
	&"hit": {"files": ["tampilan_kanan_01.png"], "speed": 1.0, "loop": false},
	&"death": {"files": ["tampilan_kanan_01.png"], "speed": 1.0, "loop": false}
}

static var _angel_animation_frames: SpriteFrames
static var _dark_knight_animation_frames: SpriteFrames

static func get_playable_heroes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for hero_id in HEROES:
		var hero: Dictionary = HEROES[hero_id].duplicate(true)
		hero["id"] = String(hero_id)
		hero["portrait"] = get_portrait_path(hero_id)
		result.append(hero)
	return result

static func get_hero(hero_id: String) -> Dictionary:
	return HEROES.get(hero_id, {}).duplicate(true)

static func get_portrait_path(hero_id: String) -> String:
	var portrait := String(HEROES[hero_id]["portrait"])
	if hero_id == ANGEL_OF_HANHAN_ID:
		var display_portrait := ANGEL_CUSTOM_FRAME_DIRECTORY + "/tampilan_hero.png"
		if ResourceLoader.exists(display_portrait):
			return display_portrait
	if hero_id == ANGEL_OF_HANHAN_ID and not ResourceLoader.exists(portrait):
		return ANGEL_CUSTOM_FRAME_DIRECTORY + "/down_01.png"
	return portrait

static func has_hero(hero_id: String) -> bool:
	return HEROES.has(hero_id)

static func get_angel_animation_frames() -> SpriteFrames:
	if _angel_animation_frames:
		return _angel_animation_frames

	_angel_animation_frames = SpriteFrames.new()
	if _angel_animation_frames.has_animation(&"default"):
		_angel_animation_frames.remove_animation(&"default")
	for animation_name in ANIMATIONS:
		var definition: Dictionary = ANIMATIONS[animation_name]
		_angel_animation_frames.add_animation(animation_name)
		_angel_animation_frames.set_animation_speed(animation_name, float(definition["speed"]))
		_angel_animation_frames.set_animation_loop(animation_name, bool(definition["loop"]))
		var frame_paths: Array[String] = []
		if CUSTOM_ANIMATION_FILES.has(animation_name):
			for custom_file in CUSTOM_ANIMATION_FILES[animation_name]:
				frame_paths.append(ANGEL_CUSTOM_FRAME_DIRECTORY + "/" + String(custom_file))
		else:
			for frame_index in definition["frames"]:
				if animation_name == &"idle":
					frame_paths.append(String(HEROES[ANGEL_OF_HANHAN_ID]["portrait"]))
				else:
					frame_paths.append("%s/row%d_frame%02d.png" % [
						ANGEL_FRAME_DIRECTORY,
						int(definition["row"]),
						int(frame_index) + 1
					])
		for frame_path in frame_paths:
			var texture := load(frame_path) as Texture2D
			if texture == null:
				push_error("Frame Angel of Hanhan tidak dapat dimuat: " + frame_path)
				continue
			_angel_animation_frames.add_frame(animation_name, texture)
	return _angel_animation_frames

static func get_dark_knight_animation_frames() -> SpriteFrames:
	if _dark_knight_animation_frames:
		return _dark_knight_animation_frames

	_dark_knight_animation_frames = SpriteFrames.new()
	if _dark_knight_animation_frames.has_animation(&"default"):
		_dark_knight_animation_frames.remove_animation(&"default")
	for animation_name in DARK_KNIGHT_ANIMATIONS:
		var definition: Dictionary = DARK_KNIGHT_ANIMATIONS[animation_name]
		_dark_knight_animation_frames.add_animation(animation_name)
		_dark_knight_animation_frames.set_animation_speed(animation_name, float(definition["speed"]))
		_dark_knight_animation_frames.set_animation_loop(animation_name, bool(definition["loop"]))
		for file_name in definition["files"]:
			var frame_path := DARK_KNIGHT_FRAME_DIRECTORY + "/" + String(file_name)
			var texture := load(frame_path) as Texture2D
			if texture == null:
				push_error("Frame Dark Knight tidak dapat dimuat: " + frame_path)
				continue
			_dark_knight_animation_frames.add_frame(animation_name, texture)
	return _dark_knight_animation_frames

static func get_hero_animation_frames(hero_id: String) -> SpriteFrames:
	if hero_id == ANGEL_OF_HANHAN_ID:
		return get_angel_animation_frames()
	return null
