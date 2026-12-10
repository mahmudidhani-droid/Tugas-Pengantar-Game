extends Area2D

@export_file("*.tscn") var target_scene: String = "res://scenes/level_boss.tscn"
@export var require_equipment: bool = true
@export var transition_cutscene: PackedScene

var transition_in_progress: bool = false

func interact() -> Error:
	if transition_in_progress:
		return ERR_BUSY

	var player := get_tree().get_first_node_in_group("player") as Player
	if not player or player.is_knocked_out:
		return ERR_UNAVAILABLE

	if require_equipment and not player.has_boss_chip():
		player.notify("PORTAL TERKUNCI", "Kamu membutuhkan [Chip NAND] dari monster penjaga sebelum bisa masuk ke Ruangan Boss!")
		return ERR_UNAUTHORIZED

	if transition_cutscene:
		transition_in_progress = true
		call_deferred("_play_cutscene_then_change_scene", player)
		return OK

	return _change_to_target_scene(player)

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
