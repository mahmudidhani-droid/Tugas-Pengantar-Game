extends RefCounted

const PLAYER_ART := "res://assets/Player/"
const ATLASES := {
	"knight": preload("res://assets/Player/equipped/knight.png"),
	"paladin": preload("res://assets/Player/equipped/paladin.png"),
	"mage_knight": preload("res://assets/Player/equipped/mage_knight.png"),
	"angel_knight": preload("res://assets/Player/equipped/angel_knight.png"),
	"dark_knight": preload("res://assets/Player/equipped/dark_knight.png"),
	"angel of hanhan": preload("res://assets/Player/equipped/angel_of_hanhan.png")
}

# The atlas cells retain the original frame dimensions and transparent margins.
const CELLS := {
	"tampilan_01.png": Vector2(4, 4),
	"tampilan_kiri_01.png": Vector2(268, 4),
	"tampilan_kanan_01.png": Vector2(785, 4),
	"tampilan_belakang_01.png": Vector2(4, 268),
	"gerakan_kiri_kanan1.png": Vector2(4, 660),
	"gerakan_01.png": Vector2(148, 268),
	"terbang_01.png": Vector2(4, 460)
}
const ANGEL_CELLS := {
	"down_01.png": Vector2(4, 4), "down_02.png": Vector2(228, 4), "down_03.png": Vector2(452, 4),
	"side_01.png": Vector2(676, 4), "side_02.png": Vector2(4, 128), "side_03.png": Vector2(228, 128),
	"up_01.png": Vector2(452, 128), "up_02.png": Vector2(676, 128), "up_03.png": Vector2(4, 252),
	"attack_01.png": Vector2(228, 252), "attack_02.png": Vector2(452, 252), "attack_03.png": Vector2(676, 252)
}

# Grip positions (normalized source pixels) and blade directions for each retained pose.
const GRIPS := {
	"knight": {
		"tampilan_01.png": [Vector2(0.365, 0.622), 37.0],
		"tampilan_kiri_01.png": [Vector2(0.479, 0.666), 145.0, true],
		"tampilan_kanan_01.png": [Vector2(0.518, 0.667), 35.0],
		"tampilan_belakang_01.png": [Vector2(0.179, 0.519), -124.0, true],
		"gerakan_kiri_kanan1.png": [Vector2(0.543, 0.544), 22.0, true],
		"gerakan_01.png": [Vector2(0.463, 0.516), 153.0],
		"terbang_01.png": [Vector2(0.522, 0.614), 151.0]
	},
	"paladin": {
		"tampilan_01.png": [Vector2(0.346, 0.604), 37.0],
		"tampilan_kiri_01.png": [Vector2(0.493, 0.661), 145.0, true],
		"tampilan_kanan_01.png": [Vector2(0.535, 0.665), 35.0],
		"tampilan_belakang_01.png": [Vector2(0.16, 0.629), -123.0, true],
		"gerakan_kiri_kanan1.png": [Vector2(0.539, 0.603), 136.0, true],
		"gerakan_01.png": [Vector2(0.447, 0.605), 43.0],
		"terbang_01.png": [Vector2(0.667, 0.655), 51.0]
	},
	"mage_knight": {
		"tampilan_01.png": [Vector2(0.304, 0.663), 41.0],
		"tampilan_kiri_01.png": [Vector2(0.534, 0.668), 149.0, true],
		"tampilan_kanan_01.png": [Vector2(0.474, 0.658), 36.0],
		"tampilan_belakang_01.png": [Vector2(0.263, 0.620), -123.0, true],
		"gerakan_kiri_kanan1.png": [Vector2(0.564, 0.589), 145.0, true],
		"gerakan_01.png": [Vector2(0.445, 0.595), 38.0],
		"terbang_01.png": [Vector2(0.539, 0.668), 145.0]
	},
	"angel_knight": {
		"tampilan_01.png": [Vector2(0.348, 0.654), 37.0],
		"tampilan_kiri_01.png": [Vector2(0.472, 0.660), 147.0, true],
		"tampilan_kanan_01.png": [Vector2(0.541, 0.663), 32.0],
		"tampilan_belakang_01.png": [Vector2(0.348, 0.662), -128.0, true],
		"gerakan_kiri_kanan1.png": [Vector2(0.554, 0.542), 38.0, true],
		"gerakan_01.png": [Vector2(0.466, 0.525), 149.0],
		"terbang_01.png": [Vector2(0.410, 0.632), 135.0]
	},
	"dark_knight": {
		"tampilan_kiri_01.png": [Vector2(0.345, 0.625), 151.0, true],
		"tampilan_kanan_01.png": [Vector2(0.675, 0.631), 29.0],
		"tampilan_belakang_01.png": [Vector2(0.236, 0.620), -128.0, true],
		"gerakan_01.png": [Vector2(0.667, 0.572), 31.0],
		"terbang_01.png": [Vector2(0.668, 0.681), 42.0]
	},
	"angel of hanhan": {
		"down_01.png": [Vector2(0.353, 0.570), 36.0],
		"down_02.png": [Vector2(0.352, 0.560), 36.0],
		"down_03.png": [Vector2(0.330, 0.552), 36.0],
		"side_01.png": [Vector2(0.552, 0.584), 29.0],
		"side_02.png": [Vector2(0.539, 0.618), 30.0],
		"side_03.png": [Vector2(0.544, 0.602), 30.0],
		"up_01.png": [Vector2(0.342, 0.583), -127.0, true],
		"up_02.png": [Vector2(0.327, 0.592), -127.0, true],
		"up_03.png": [Vector2(0.334, 0.597), -127.0, true],
		"attack_01.png": [Vector2(0.357, 0.573), 16.0],
		"attack_02.png": [Vector2(0.454, 0.643), 32.0],
		"attack_03.png": [Vector2(0.431, 0.592), 26.0]
	}
}

static var _cached_frames: Dictionary[Texture2D, Dictionary] = {}

static func get_frame(original: Texture2D) -> Dictionary:
	if original == null:
		return {}
	if not _cached_frames.has(original):
		_cached_frames[original] = _make_frame(original)
	return _cached_frames[original]

static func _make_frame(original: Texture2D) -> Dictionary:
	var path := original.resource_path
	if not path.begins_with(PLAYER_ART):
		return {}
	var skin := path.trim_prefix(PLAYER_ART).get_slice("/", 0)
	var file := path.get_file()
	var grip: Array = GRIPS.get(skin, {}).get(file, [])
	if grip.is_empty():
		return {}
	var is_angel := skin == "angel of hanhan"
	var is_back := file == "tampilan_belakang_01.png" or (is_angel and file.begins_with("up_"))
	var texture: Texture2D = original
	if not is_back or skin == "mage_knight" or is_angel:
		var cell := AtlasTexture.new()
		cell.atlas = ATLASES[skin]
		cell.region = Rect2((ANGEL_CELLS if is_angel else CELLS)[file], original.get_size())
		cell.filter_clip = true
		texture = cell
	return {
		"texture": texture,
		"hand": grip[0] * original.get_size(),
		"angle": grip[1],
		"faces_left": grip.size() > 2,
		"behind": is_back
	}
