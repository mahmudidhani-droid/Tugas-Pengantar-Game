extends Node

const ENEMY_SCENES := [
	"res://scenes/logic_enemy.tscn",
	"res://scenes/logic_boss.tscn",
	"res://scenes/dark_guard.tscn",
	"res://scenes/dark_wolf.tscn",
	"res://scenes/dark_wolf_quiz.tscn",
	"res://scenes/ice_guard.tscn",
	"res://scenes/ice_wolf.tscn",
	"res://scenes/ice_wolf_quiz.tscn",
	"res://scenes/ice_golem_quiz.tscn",
	"res://scenes/ice_golem_boss.tscn",
	"res://scenes/volcanic_boss_02.tscn",
	"res://scenes/grim_reaper_guard.tscn",
	"res://scenes/grim_reaper_patrol.tscn",
	"res://scenes/grim_reaper_quiz.tscn",
	"res://scenes/grim_reaper_boss_04.tscn",
	"res://scenes/griffin_guardian.tscn",
	"res://scenes/angel_boss_05.tscn"
]

const BOSS_LEVELS := [
	"res://scenes/level_boss_02.tscn",
	"res://scenes/level_boss_03.tscn"
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var player_scene := load("res://scenes/player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	if player.collision_mask & 8 != 0:
		_fail("Player body must not collide with monster/boss bodies (layer 8)")
		return
	if player.collision_mask & 1 == 0:
		_fail("Player body must still collide with walls (layer 1)")
		return
	player.free()

	for path in ENEMY_SCENES:
		var scene := load(path) as PackedScene
		if scene == null:
			_fail("Cannot load %s" % path)
			return
		var enemy := scene.instantiate()
		if enemy is CharacterBody2D:
			var body := enemy as CharacterBody2D
			if body.collision_mask & 2 != 0:
				_fail("%s must not collide with/push the player body (layer 2)" % path)
				return
			if body.collision_layer & 8 == 0:
				_fail("%s should stay on layer 8 so player attacks can still hit it" % path)
				return
		enemy.free()

	# Uji runtime: player berada di bawah boss lalu bergerak menembus boss tanpa terjepit.
	for level_path in BOSS_LEVELS:
		var level := (load(level_path) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		await get_tree().physics_frame
		var boss := level.get_node("LogicBoss") as CharacterBody2D
		boss.set("area_attack_timer", 999.0)
		boss.set_physics_process(false)
		var lv_player := level.get_node("Player") as CharacterBody2D
		lv_player.set_physics_process(false)
		lv_player.global_position = boss.global_position + Vector2(0, 30)
		await get_tree().physics_frame
		var start := lv_player.global_position
		var collision := lv_player.move_and_collide(Vector2(0, -60))
		if collision != null and collision.get_collider() == boss:
			_fail("Player got blocked by boss body in %s" % level_path)
			return
		if lv_player.global_position.y > start.y - 50.0:
			_fail("Player should pass under/over the boss freely in %s (moved %.1f px)" % [level_path, start.y - lv_player.global_position.y])
			return
		level.queue_free()
		await get_tree().process_frame

	print("Enemy pass-through smoke test passed")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
