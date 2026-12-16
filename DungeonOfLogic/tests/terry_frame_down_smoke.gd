extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_boss_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	var anim := boss.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if anim == null:
		push_error("Terry Frame AnimatedSprite2D missing on the Level 3 boss")
		get_tree().quit(1)
		return
	if anim.sprite_frames.has_animation("attack_bawah_1") or anim.sprite_frames.has_animation("attack_bawah_2"):
		push_error("attack_bawah_1/2 must be removed because down attack was replaced by area attack")
		get_tree().quit(1)
		return
	if boss.get_node_or_null("EfekSerangan") != null:
		push_error("EfekSerangan node must be removed from IceGolemBoss")
		get_tree().quit(1)
		return
	if not anim.sprite_frames.has_animation("attack_area") or boss.get_node_or_null("EfekSeranganArea") == null:
		push_error("IceGolemBoss must expose attack_area and EfekSeranganArea")
		get_tree().quit(1)
		return

	# Karakter di bawah bos: memakai serangan kombo biasa (bukan serangan bawah)
	var target := Node2D.new()
	level.add_child(target)
	boss.set_physics_process(false)
	target.global_position = boss.global_position + Vector2(10.0, 40.0)
	boss.call("_start_attack_sequence", target)
	await get_tree().process_frame
	if anim.animation != StringName("attack_kanan_1"):
		push_error("Below target should now use normal melee attack_kanan_1, got %s" % anim.animation)
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Terry Frame down-attack removal smoke test passed")
	get_tree().quit(0)
