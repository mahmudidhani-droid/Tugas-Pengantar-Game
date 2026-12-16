extends Area2D
class_name LevelPortal

@export_file("*.tscn") var target_scene: String = "res://scenes/level_boss.tscn"
@export var require_equipment: bool = true
@export var transition_cutscene: PackedScene
@export var required_crystal_switches: Array[NodePath] = []

var transition_in_progress: bool = false

func interact() -> Error:
	if transition_in_progress:
		return ERR_BUSY

	var player := get_tree().get_first_node_in_group("player") as Player
	if not player or player.is_knocked_out:
		return ERR_UNAVAILABLE

	if not are_required_crystals_active():
		var progress := get_crystal_activation_progress()
		player.notify(
			"PORTAL TERKUNCI",
			"Aktifkan semua kristal dengan menjawab soal terlebih dahulu (%d/%d)." % [progress.x, progress.y]
		)
		return ERR_UNAUTHORIZED

	if require_equipment and not player.has_boss_chip():
		player.notify("PORTAL TERKUNCI", "Kamu membutuhkan [Chip NAND] dari monster penjaga sebelum bisa masuk ke Ruangan Boss!")
		return ERR_UNAUTHORIZED

	if transition_cutscene:
		transition_in_progress = true
		call_deferred("_play_cutscene_then_change_scene", player)
		return OK

	return _change_to_target_scene(player)

func are_required_crystals_active() -> bool:
	var progress := get_crystal_activation_progress()
	return progress.x >= 0 and progress.x == progress.y

func get_crystal_activation_progress() -> Vector2i:
	var active_count := 0
	for switch_path in required_crystal_switches:
		var crystal := get_node_or_null(switch_path) as LogicSwitch
		if crystal == null:
			push_error("Required crystal path %s on portal %s is missing or is not a LogicSwitch." % [switch_path, name])
			return Vector2i(-1, required_crystal_switches.size())
		if crystal.use_quiz_mode and crystal.quiz_passed and crystal.is_active:
			active_count += 1
	return Vector2i(active_count, required_crystal_switches.size())

func _play_cutscene_then_change_scene(player: Player) -> void:
	if not is_instance_valid(player) or not is_inside_tree():
		transition_in_progress = false
		return

	var cutscene := transition_cutscene.instantiate()
	var video_player := cutscene.get_node_or_null("Video") as VideoStreamPlayer
	if video_player == null or video_player.stream == null:
		push_error("Transition cutscene must contain a VideoStreamPlayer named Video with a stream.")
		cutscene.free()
		transition_in_progress = false
		return

	var tree := get_tree()
	player.set_controls_enabled(false)
	tree.paused = true
	tree.root.add_child(cutscene)
	video_player.play()
	await video_player.finished

	if is_instance_valid(cutscene):
		cutscene.queue_free()
	tree.paused = false
	if not is_instance_valid(player) or not is_inside_tree():
		transition_in_progress = false
		return

	var error := _change_to_target_scene(player)
	if error != OK:
		player.set_controls_enabled(true)
		transition_in_progress = false

func _change_to_target_scene(player: Player) -> Error:
	var error := get_tree().change_scene_to_file(target_scene)
	if error != OK:
		push_error("Could not change portal scene to %s: %s" % [target_scene, error_string(error)])
		return error

	if require_equipment:
		player.consume_boss_chip()
	return error
