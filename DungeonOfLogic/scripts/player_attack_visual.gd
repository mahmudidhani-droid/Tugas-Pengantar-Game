extends Node2D

const LOOT_TABLE := preload("res://scripts/loot_table.gd")

@export var unarmed_effect: Texture2D
@export var slash_effect: Texture2D
@export var thrust_effect: Texture2D
@export var cast_effect: Texture2D

@onready var effect: Sprite2D = $Effect
@onready var grip: Node2D = $Grip
@onready var weapon_sprite: Sprite2D = $Grip/Weapon

func play(weapon: Dictionary, direction: Vector2, duration: float) -> Tween:
	rotation = direction.angle()
	weapon_sprite.texture = weapon.get("icon")
	weapon_sprite.visible = weapon_sprite.texture != null
	if weapon_sprite.visible:
		var size := weapon_sprite.texture.get_size()
		weapon_sprite.scale = Vector2.ONE * (28.0 / maxf(size.x, size.y))
		weapon_sprite.rotation_degrees = -float(weapon.get("sprite_angle", -52.0))

	grip.position = Vector2(8, 0)
	grip.rotation_degrees = 0.0
	effect.position = Vector2(24, 0)
	effect.modulate.a = 0.9

	var animation := create_tween().set_parallel()
	match weapon.get("attack_motion", LOOT_TABLE.AttackMotion.UNARMED):
		LOOT_TABLE.AttackMotion.SLASH:
			effect.texture = slash_effect
			effect.scale = Vector2.ONE * 0.58
			grip.rotation_degrees = -58.0
			animation.tween_property(grip, "rotation_degrees", 55.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		LOOT_TABLE.AttackMotion.THRUST:
			effect.texture = thrust_effect
			effect.scale = Vector2.ONE * 0.7
			grip.position.x = 3.0
			var extension_time := duration * 0.45
			animation.tween_property(grip, "position:x", 14.0, extension_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			animation.tween_property(grip, "position:x", 5.0, duration - extension_time).from(14.0).set_delay(extension_time)
			animation.tween_property(effect, "position:x", 31.0, extension_time)
		LOOT_TABLE.AttackMotion.CAST:
			effect.texture = cast_effect
			effect.scale = Vector2.ONE * 0.4
			effect.position.x = 28.0
			grip.rotation_degrees = -36.0
			animation.tween_property(grip, "rotation_degrees", -12.0, duration)
			animation.tween_property(effect, "scale", Vector2.ONE * 0.88, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_:
			effect.texture = unarmed_effect
			effect.scale = Vector2.ONE * 0.36
			animation.tween_property(effect, "scale", Vector2.ONE * 0.52, duration)

	animation.tween_property(effect, "modulate:a", 0.0, duration)
	show()
	return animation
