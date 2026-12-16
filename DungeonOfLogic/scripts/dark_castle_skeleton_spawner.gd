extends Node2D
class_name DarkCastleSkeletonSpawner

@export var skeleton_scene: PackedScene = preload("res://scenes/dark_castle_skeleton.tscn")
@export var spawn_interval: float = 3.0
@export var grid_cell_size: int = 8
@export var clearance_radius: float = 10.0
@export var map_size: Vector2i = Vector2i(640, 360)
@export var spawn_points: Array[Vector2] = [
	Vector2(248, 198),
	Vector2(280, 194),
	Vector2(320, 196),
	Vector2(358, 194),
	Vector2(390, 198)
]

var spawn_timer: float = 0.0
var next_spawn_index: int = 0
var astar: AStarGrid2D
var grid_ready: bool = false


func _ready() -> void:
	spawn_timer = spawn_interval
	call_deferred("_build_nav_grid_deferred")


func _build_nav_grid_deferred() -> void:
	await get_tree().physics_frame
	build_nav_grid()


func build_nav_grid() -> void:
	var cols := maxi(1, map_size.x / grid_cell_size)
	var rows := maxi(1, map_size.y / grid_cell_size)

	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, cols, rows)
	astar.cell_size = Vector2(grid_cell_size, grid_cell_size)
	astar.offset = Vector2(grid_cell_size * 0.5, grid_cell_size * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()

	var world := get_world_2d()
	if world == null:
		grid_ready = true
		return

	var space := world.direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = clearance_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var half := grid_cell_size * 0.5
	for y in range(rows):
		for x in range(cols):
			query.transform = Transform2D(0.0, Vector2(x * grid_cell_size + half, y * grid_cell_size + half))
			if not space.intersect_shape(query, 1).is_empty():
				astar.set_point_solid(Vector2i(x, y), true)

	grid_ready = true


func find_path(from_pos: Vector2, to_pos: Vector2) -> PackedVector2Array:
	if not grid_ready:
		build_nav_grid()
	if astar == null:
		return PackedVector2Array([to_pos])

	var start_cell := _find_nearest_walkable_cell(_pos_to_cell(from_pos))
	var end_cell := _find_nearest_walkable_cell(_pos_to_cell(to_pos))
	if start_cell.x < 0 or end_cell.x < 0:
		return PackedVector2Array([to_pos])

	var path := astar.get_point_path(start_cell, end_cell)
	if path.is_empty():
		return PackedVector2Array([to_pos])

	# Drop starting cell if we are already very close to it
	if path.size() > 1 and from_pos.distance_to(path[0]) <= float(grid_cell_size):
		path.remove_at(0)
	return path


func _pos_to_cell(pos: Vector2) -> Vector2i:
	var cols := astar.region.size.x
	var rows := astar.region.size.y
	return Vector2i(
		clampi(int(pos.x / float(grid_cell_size)), 0, cols - 1),
		clampi(int(pos.y / float(grid_cell_size)), 0, rows - 1)
	)


func _find_nearest_walkable_cell(cell: Vector2i) -> Vector2i:
	if not astar.is_point_solid(cell):
		return cell
	var cols := astar.region.size.x
	var rows := astar.region.size.y
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if c.x >= 0 and c.x < cols and c.y >= 0 and c.y < rows and not astar.is_point_solid(c):
					return c
	return Vector2i(-1, -1)


func _physics_process(delta: float) -> void:
	if skeleton_scene == null or spawn_points.is_empty():
		return

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		spawn_one()


func spawn_one() -> Node2D:
	if skeleton_scene == null or spawn_points.is_empty():
		return null
	var parent_node := get_parent()
	if parent_node == null:
		return null
	var skeleton := skeleton_scene.instantiate() as Node2D
	skeleton.global_position = spawn_points[next_spawn_index]
	skeleton.z_index = 2
	skeleton.set("nav_provider", self)
	next_spawn_index = (next_spawn_index + 1) % spawn_points.size()
	parent_node.add_child(skeleton)
	return skeleton
