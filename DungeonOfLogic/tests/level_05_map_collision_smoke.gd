extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node2D = (load("res://scenes/level_05.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var blockers := level.get_node("MapBlockers") as StaticBody2D
	if blockers == null or blockers.find_children("*", "CollisionPolygon2D", true, false).size() < 20:
		push_error("Level 5 should have collision boundaries for the red-marked map obstacles")
		get_tree().quit(1)
		return

	for blocked_point in [
		Vector2(25, 20),
		Vector2(30, 90),
		Vector2(65, 110),
		Vector2(95, 195),
		Vector2(190, 55),
		Vector2(190, 110),
		Vector2(235, 175),
		Vector2(285, 140),
		Vector2(360, 140),
		Vector2(450, 50),
		Vector2(460, 100),
		Vector2(600, 80),
		Vector2(610, 200),
		Vector2(180, 210),
		Vector2(120, 310),
		Vector2(245, 310),
		Vector2(285, 310),
		Vector2(375, 320),
		Vector2(500, 320)
	]:
		if not _point_hits_map_blockers(blockers, blocked_point):
			push_error("Marked Level 5 map obstacle should block the player at %s" % blocked_point)
			get_tree().quit(1)
			return

	for walkable_point in [
		Vector2(320, 70),
		Vector2(320, 220),
		Vector2(320, 245),
		Vector2(200, 160),
		Vector2(520, 150),
		Vector2(71, 252),
		Vector2(554, 242),
		Vector2(320, 290)
	]:
		if _point_hits_map_blockers(blockers, walkable_point):
			push_error("Level 5 walkway or switch approach should remain open at %s" % walkable_point)
			get_tree().quit(1)
			return

	level.queue_free()
	await get_tree().process_frame
	print("Level 5 map collision smoke test passed")
	get_tree().quit(0)

func _point_hits_map_blockers(blockers: StaticBody2D, position: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = position
	query.collision_mask = 1
	query.collide_with_bodies = true
	for result in get_viewport().world_2d.direct_space_state.intersect_point(query):
		if result["collider"] == blockers:
			return true
	return false
